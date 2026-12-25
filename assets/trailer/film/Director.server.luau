--!strict
-- Director: sets each shot of the trailer up on the server. It only exists in the copy of the place that assets/trailer/film/build.py
-- makes. `ServerStorage.Film:Invoke("A1,A2")` shoots those one after the other and returns when the last one is over.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local GiantConfig = require(ReplicatedStorage.Shared.Config.Giant)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Shots = require(ReplicatedStorage.FilmShots)

local Services = ServerScriptService.Server.Services
local Beasts = require(Services.Beasts) :: any
local Carts = require(Services.Carts) :: any
local CartActions = require(Services.Carts.Actions) :: any
local CartRepair = require(Services.Carts.Repair) :: any
local DevTools = require(Services.DevTools) :: any
local Movement = require(Services.Movement) :: any
local Night = require(Services.Night) :: any
local Pen = require(Services.Pen) :: any
local PlayerSession = require(Services.PlayerSession) :: any
local Trip = require(Services.Trip) :: any
local Capture = require(Services.Trip.Capture) :: any
local Giant = require(Services.Giant) :: any
local Meters = require(Services.Trip.Meters) :: any
local World = require(Services.World) :: any

-- From when the scene is set until the slate: what comes by streaming has to be there.
local SETTLE = 2.5
-- How long into its shot a giant begins to open its eyes.
local EYES = 0.9
-- The beasts this near the shot, but its own, go away.
local CLEAR = 70
-- What the player walks to on the treadmill would take minutes: here it is given.
local SPEED_GIFTS = 1
local REBIRTHS = 4

-- Nobody's avatar: the R15 dummy of Studio, grey and with the face of always, the one of the pictures of the page
-- (assets/page/make/bpy_paint.py). What a description leaves out is what the plain body of Roblox has.
local STONE = Color3.fromRGB(163, 162, 165)
local function actor(): HumanoidDescription
	local look = Instance.new("HumanoidDescription")
	look.HeadColor, look.TorsoColor = STONE, STONE
	look.LeftArmColor, look.RightArmColor = STONE, STONE
	look.LeftLegColor, look.RightLegColor = STONE, STONE
	look.BodyTypeScale, look.ProportionScale = 0, 0
	return look
end

-- Born with that body: given to one who is already there, it brings other animations, and the walk of before keeps playing under
-- them for good, so that whoever stands still moves their legs.
local function cast(player: Player)
	player:LoadCharacterWithHumanoidDescriptionAsync(actor())
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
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
	-- No free Second Chance: the beast that runs away in the film would be saved.
	session.profile.secondChances = 0
	cast(player)
	DevTools.openBiomes(player)
	-- Before the Speed: a rebirth may take it. The fourth gives the cart of three places.
	for _ = 1, REBIRTHS do
		DevTools.addRebirth(player)
	end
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
		local night = NightRules.at(Night.now())
		if night.phase == "Day" and Night.now() + seconds < night.startsAt - 16 then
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
		-- A rare one raises a column of light that is seen from everywhere.
		local isNear = (beast.position - around).Magnitude < CLEAR
			or beast.mutation ~= nil
			or BeastRegistry.get(beast.species).rarity == "Legendary"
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
	-- One that wakes up by itself changes the light of the shot.
	while Giant.current() do
		task.wait(0.5)
	end
	if shot.night then
		Night.jump("Normal")
		while NightRules.at(Night.now()).phase ~= "Deep" do
			task.wait(0.2)
		end
	else
		waitForDay(
			shot.seconds
				+ SETTLE
				+ (shot.early or 0)
				+ (if shot.wakes then GiantConfig.StirSeconds else 0)
				+ 2
		)
	end
	-- The plot the player got: not the same in every server.
	local plot = WorldLayout.plot(World.plotOf(session))
	local home = Vector3.new(plot.delivery.center.x, 0, plot.delivery.center.z)
	Workspace:SetAttribute("FilmHome", home)
	local origin = if shot.atHome then home else Vector3.zero
	local from = origin + shot.from
	clear(session, from)
	if shot.pen then
		from = Vector3.new(plot.spawn.x - 6, from.Y, plot.spawn.z)
		Workspace:SetAttribute("FilmBeast", Vector3.new(plot.pen.x, 0, plot.pen.z))
	end
	if (shot.cart == true) ~= Carts.isOut(session) then
		-- It is taken out, and put away, on the own plot, with nothing in the arms.
		Movement.teleport(session, CFrame.new(plot.spawn.x, 4, plot.spawn.z))
		task.wait(1)
		-- The last beast that got away left it broken.
		CartRepair.home(session)
		local taken = CartActions.mover(if shot.cart then "out" else "parked")(session, {})
		if not taken.ok then
			warn(`Film: {name} has no cart: {taken.code}`)
		end
		task.wait(1)
	end
	Movement.teleport(session, CFrame.lookAt(from, from + shot.facing))
	if shot.cart then
		-- The cart comes after its owner.
		task.wait(1)
	end
	local first: string? = nil
	for index, beast in shot.beasts or {} do
		local id = Beasts.spawn(beast.species, origin + beast.at)
		Beasts.moveTo(id, origin + beast.at, beast.facing)
		first = first or id
		if shot.carries and (index == 1 or shot.cart) and not Capture.bring(session, id) then
			warn(`Film: {name} could not load {beast.species}`)
		end
	end
	if first then
		Workspace:SetAttribute("FilmBeast", origin + (shot.beasts :: any)[1].at)
	end
	Workspace:SetAttribute("FilmBeastId", first)
	local early = shot.early or 0
	local settle = SETTLE + early
	if shot.wakes then
		-- Its eyes begin to open a moment after the slate.
		Giant.wakeNow(shot.wakes)
		settle = GiantConfig.StirSeconds - EYES
	end
	local at = Workspace:GetServerTimeNow() + settle
	Workspace:SetAttribute("FilmAt", at)
	Workspace:SetAttribute("Film", name)
	task.wait(settle - early - 0.4)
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
	-- When it began, by the clock takes.py counts from.
	return string.format("%s %.3f", name, at)
end

local film = Instance.new("BindableFunction")
film.Name = "Film"
film.OnInvoke = function(names: string): string
	while not ready do
		task.wait(0.2)
	end
	-- "wait 40": returns when there are that many seconds of day left, so that no recording is spent on a night.
	local wanted = string.match(names, "^wait (%d+)$")
	if wanted then
		waitForDay(tonumber(wanted) :: number)
		return "day"
	end
	local session, said = sessionOf(), {}
	for name in string.gmatch(names, "[%w]+") do
		local ok, result = pcall(shoot, session, name)
		table.insert(said, if ok then result else `{name}: {result}`)
	end
	return table.concat(said, "\n")
end
film.Parent = ServerStorage
