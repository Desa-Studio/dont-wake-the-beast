--!strict
-- Director: sets each shot of the trailer up on the server. It only exists in the copy of the place that assets/trailer/film/build.py
-- makes. `ServerStorage.Film:Invoke("A1,A2")` shoots those one after the other and returns when the last one is over.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Shots = require(ReplicatedStorage.FilmShots)

local Services = ServerScriptService.Server.Services
local Beasts = require(Services.Beasts) :: any
local DevTools = require(Services.DevTools) :: any
local Movement = require(Services.Movement) :: any
local Pen = require(Services.Pen) :: any
local PlayerSession = require(Services.PlayerSession) :: any
local Trip = require(Services.Trip) :: any
local Capture = require(Services.Trip.Capture) :: any
local Meters = require(Services.Trip.Meters) :: any
local World = require(Services.World) :: any

-- From when the scene is set until the slate: what comes by streaming has to be there.
local SETTLE = 2.5
-- The beasts this near the shot, but its own, go away.
local CLEAR = 70
-- What the player walks to on the treadmill would take minutes: here it is given.
local SPEED_GIFTS = 1

-- Nobody's avatar: the plain body of Roblox in the colours of the pictures of the page, with a hair of Roblox's own.
local function actor(): HumanoidDescription
	local look = Instance.new("HumanoidDescription")
	local skin, top, legs =
		Color3.fromHex("eaa67c"), Color3.fromHex("ffb31a"), Color3.fromHex("2b3a67")
	look.HeadColor, look.LeftArmColor, look.RightArmColor = skin, skin, skin
	look.TorsoColor = top
	look.LeftLegColor, look.RightLegColor = legs, legs
	look.HairAccessory = "63690008"
	return look
end

local function dress(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	if not character:IsDescendantOf(Workspace) then
		character.AncestryChanged:Wait()
	end
	local ok, problem = pcall(function()
		humanoid:ApplyDescriptionAsync(actor())
	end)
	if not ok then
		warn(`Film: the actor is not dressed: {problem}`)
	end
end

local function sessionOf(): any
	local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	local session = PlayerSession.get(player)
	while
		session == nil
		or session.state ~= "ready"
		or session.profile == nil
		or player.Character == nil
	do
		task.wait(0.2)
		session = PlayerSession.get(player)
	end
	return session
end

local function fillPen(session: any, species: { string })
	for _, id in species do
		if Pen.countOf(session) >= #species then
			return
		end
		local beast = Beasts.spawn(id, Movement.positionOf(session))
		if not Trip.bringHome(session, beast) then
			Beasts.apply(beast, "Vanished")
			return
		end
	end
end

local ready = false
task.spawn(function()
	local session = sessionOf()
	local player: Player = session.player
	session.profile.tutorialStep = 6
	player.CharacterAdded:Connect(dress)
	dress(player.Character :: Model)
	DevTools.openBiomes(player)
	for _ = 1, SPEED_GIFTS do
		DevTools.addSpeed(player)
	end
	local stage = Workspace:FindFirstChild("DevTrial", true)
	if stage then
		stage:Destroy()
	end
	-- Before any shot: the first beast of a kind that comes home has a film of its own, of three seconds.
	fillPen(session, Shots.A8.pen or {})
	task.wait(8)
	ready = true
end)

-- The night would change the light of a shot: it waits for a day long enough for it.
local function waitForDay(seconds: number)
	while true do
		local night = NightRules.at(Workspace:GetServerTimeNow())
		if
			night.phase == "Day"
			and Workspace:GetServerTimeNow() + seconds < night.startsAt - 16
		then
			return
		end
		task.wait(1)
	end
end

local function clear(session: any, around: Vector3)
	Trip.cancel(session)
	for _, id in Trip.cargoOf(session) do
		Meters.remove(session, id)
		Beasts.apply(id, "Escaped")
		Beasts.apply(id, "Vanished")
	end
	for _, beast in Beasts.all() do
		local isNear = (beast.position - around).Magnitude < CLEAR
		if isNear and (beast.state == "Sleeping" or beast.state == "Loose") then
			Beasts.apply(beast.id, "Vanished")
		end
	end
end

local function shoot(session: any, name: string): string
	local shot = Shots[name]
	if shot == nil then
		return `{name}: no such shot`
	end
	waitForDay(shot.seconds + SETTLE + 2)
	clear(session, shot.from)
	if shot.cart and require(Services.Rebirth).cartsOf(session) == 0 then
		DevTools.addRebirth(session.player)
	end
	local from = shot.from
	-- The plot the player got: not the same in every server.
	local plot = WorldLayout.plot(World.plotOf(session))
	Workspace:SetAttribute(
		"FilmHome",
		Vector3.new(plot.delivery.center.x, 0, plot.delivery.center.z)
	)
	if shot.pen then
		from = Vector3.new(plot.spawn.x - 6, from.Y, plot.spawn.z)
		Workspace:SetAttribute("FilmBeast", Vector3.new(plot.pen.x, 0, plot.pen.z))
	end
	Movement.teleport(session, CFrame.lookAt(from, from + shot.facing))
	local first: string? = nil
	for index, beast in shot.beasts or {} do
		local id = Beasts.spawn(beast.species, beast.at)
		Beasts.moveTo(id, beast.at, beast.facing)
		first = first or id
		if shot.carries and (index == 1 or shot.cart) and not Capture.bring(session, id) then
			warn(`Film: {name} could not load {beast.species}`)
		end
	end
	if first then
		Workspace:SetAttribute("FilmBeast", (shot.beasts :: any)[1].at)
	end
	Workspace:SetAttribute("FilmBeastId", first)
	local at = Workspace:GetServerTimeNow() + SETTLE
	Workspace:SetAttribute("FilmAt", at)
	Workspace:SetAttribute("Film", name)
	task.wait(SETTLE - 0.4)
	if shot.carries then
		-- Loaded a moment ago: what it lost since then does not matter.
		local bar = Trip.metersOf(session)[1]
		Meters.raiseTo(session, 100)
		Meters.bump(session, 100 - shot.carries)
		if bar == nil then
			warn(`Film: {name} has nothing in the arms`)
		end
	end
	for _, drop in shot.drops or {} do
		task.delay(at + drop.at - Workspace:GetServerTimeNow(), function()
			Meters.bump(session, drop.loss)
		end)
	end
	-- Where the beast of the shot is, for the camera: it may run.
	while Workspace:GetServerTimeNow() < at + shot.seconds + 0.3 do
		local record = if first then Beasts.get(first) else nil
		if record and record.state ~= "Carried" then
			Workspace:SetAttribute("FilmBeast", record.position)
		end
		task.wait()
	end
	Workspace:SetAttribute("Film", "")
	return `{name}: ok`
end

local film = Instance.new("BindableFunction")
film.Name = "Film"
film.OnInvoke = function(names: string): string
	while not ready do
		task.wait(0.2)
	end
	local session, said = sessionOf(), {}
	for name in string.gmatch(names, "[%w]+") do
		local ok, result = pcall(shoot, session, name)
		table.insert(said, if ok then result else `{name}: {result}`)
	end
	return table.concat(said, "\n")
end
film.Parent = ServerStorage
