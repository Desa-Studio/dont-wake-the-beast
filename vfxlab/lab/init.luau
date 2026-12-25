--!strict
-- Lab: the laboratory of effects. `start` puts every look on its pad and plays it over and over, to walk
-- among them; `strip` stops the clock of one at each moment asked for and says so with a strip of colours
-- in a corner, which vfxlab/strip.py reads to photograph the window. Nothing here goes into the game.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Kit = require(script.Kit)
local Sky = require(script.Sky)
local Stage = require(script.Stage)
local Looks = script.Looks
local Aura = require(Looks.Aura)
local AuraGame = require(Looks.AuraGame)
local BurstGame = require(Looks.BurstGame)
local Crown = require(Looks.Crown)
local Ring = require(Looks.Ring)

type Player = {
	advance: (seconds: number, eye: Vector3) -> (),
	stop: () -> (),
	hold: (isHeld: boolean) -> (),
	at: number,
	look: Kit.Look,
}

export type Shot = {
	look: string,
	-- Seconds from the hit.
	times: { number },
	-- How far the camera is, and how high.
	studs: number?,
	height: number?,
	-- What it looks at, over the ground.
	aim: number?,
	fov: number?,
	sky: string?,
	-- "Dark" is the floor of Swamp and "Light" the snow of Frost.
	floor: string?,
	low: boolean?,
}

-- `execute_luau` gets a copy of this module of its own: an attribute is what tells the first one to clear the pads.
local BUSY = "LabShoots"

local Lab = {}

local LOOKS: { [string]: Kit.Builder } = {
	Birth = require(Looks.Birth),
	BirthVoid = require(Looks.BirthVoid),
	Strike = require(Looks.Strike),
	Trial = require(Looks.Trial),
	Star = require(Looks.Star),
	RingSmall = Ring(14, 0.7, "Crystal"),
	RingBig = Ring(40, 1.05, "Shadow"),
	AuraGolden = Aura("Golden"),
	AuraCrystal = Aura("Crystal"),
	AuraShadow = Aura("Shadow"),
	AuraGameGolden = AuraGame("Golden"),
	AuraGameCrystal = AuraGame("Crystal"),
	AuraGameShadow = AuraGame("Shadow"),
	CrownGolden = Crown("Golden"),
	CrownCrystal = Crown("Crystal"),
	CrownShadow = Crown("Shadow"),
	BothGolden = Crown("Golden", true),
	BothCrystal = Crown("Crystal", true),
	BothShadow = Crown("Shadow", true),
	OldGolden = AuraGame("Golden", true),
	BurstGolden = BurstGame("Golden", false),
	OldBurstGolden = BurstGame("Golden", true),
	OldCrystal = AuraGame("Crystal", true),
	BurstCrystal = BurstGame("Crystal", false),
	OldBurstCrystal = BurstGame("Crystal", true),
	OldShadow = AuraGame("Shadow", true),
	BurstShadow = BurstGame("Shadow", false),
	OldBurstShadow = BurstGame("Shadow", true),
}
local ORDER =
	{ "AuraGolden", "AuraCrystal", "AuraShadow", "RingSmall", "Birth", "Star", "RingBig", "Strike" }

-- Plays `build` under `folder`: its clock goes only through `advance`.
local function play(build: Kit.Builder, folder: Folder, options: Kit.Options): Player
	local look = build(folder, options)
	local self = { at = -look.lead - 0.001, look = look }
	local owed: { [ParticleEmitter]: number } = {}
	function self.advance(seconds: number, eye: Vector3)
		local before = self.at
		self.at += seconds
		for _, cue in look.cues do
			if cue.at > before and cue.at <= self.at then
				cue.emitter:Emit(cue.count)
			end
		end
		for _, stream in look.streams do
			if self.at >= stream.from and self.at <= stream.to then
				local due = (owed[stream.emitter] or 0) + seconds * stream.rate
				owed[stream.emitter] = due % 1
				if due >= 1 then
					stream.emitter:Emit(math.floor(due))
				end
			end
		end
		look.step(self.at, eye)
	end
	function self.hold(isHeld: boolean)
		for _, item in folder:GetDescendants() do
			if item:IsA("ParticleEmitter") then
				item.TimeScale = if isHeld then 0 else 1
			end
		end
	end
	function self.stop()
		if look.reset then
			look.reset()
		end
		folder:Destroy()
	end
	return self
end

local function folderFor(name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = workspace
	return folder
end

-- A strip of twelve squares in the corner: two that never change, nine bits and the odd one.
local function strip(): (number) -> ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LabStrip"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 1000
	local squares = {}
	for index = 1, 12 do
		local square = Instance.new("Frame")
		square.BorderSizePixel = 0
		square.Size = UDim2.fromOffset(12, 12)
		square.Position = UDim2.new(0, (index - 1) * 12, 1, -12)
		square.Parent = gui
		table.insert(squares, square)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return function(number: number)
		local ones = 0
		for bit = 0, 8 do
			local isOn = bit32.band(number, bit32.lshift(1, bit)) ~= 0
			ones += if isOn then 1 else 0
			squares[bit + 3].BackgroundColor3 = if isOn
				then Color3.new(1, 1, 1)
				else Color3.new(0, 0, 0)
		end
		squares[1].BackgroundColor3 = Color3.new(1, 0, 1)
		squares[2].BackgroundColor3 = Color3.new(0, 1, 0)
		squares[12].BackgroundColor3 = if ones % 2 == 1
			then Color3.new(1, 1, 1)
			else Color3.new(0, 0, 0)
	end
end

local showing: ((number) -> ())? = nil
local walking: RBXScriptConnection? = nil
local walkers: { Player } = {}
local asleep: { Model } = {}

local function quiet()
	if walking then
		walking:Disconnect()
		walking = nil
	end
	for _, one in walkers do
		one.stop()
	end
	walkers = {}
	for _, beast in asleep do
		beast:Destroy()
	end
	asleep = {}
end

-- Has the player show, or not: they would stand in the way of the photos.
local function showPlayer(isShown: boolean)
	local character = Players.LocalPlayer.Character
	for _, item in if character then character:GetDescendants() else {} do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = if isShown then 0 else 1
		end
	end
	if character and character.PrimaryPart then
		character:PivotTo(CFrame.new(0, 4, if isShown then 40 else 700))
	end
end

-- Shows every shot of `shots`, one frozen moment after another, each for `rest` seconds; their numbers are
-- 1, 2, 3… in the strip, and 0 means that the next one is on its way. Gives how many there were and the size
-- of the viewport, which strip.py asks for.
function Lab.strip(shots: { Shot }, rest: number?): string
	-- A name that is not there would leave the camera and the player as the photos need them.
	for index, shot in shots do
		assert(LOOKS[shot.look], `shot {index}: there is no look "{shot.look}"`)
		assert(Sky.has(shot.sky or "Swamp"), `shot {index}: there is no sky "{shot.sky}"`)
	end
	workspace:SetAttribute(BUSY, true)
	showPlayer(false)
	local show = showing or strip()
	showing = show
	show(0)
	local camera = workspace.CurrentCamera
	local own, ownFov = camera.CameraType, camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	local count = 0
	for _, shot in shots do
		Stage.floor(shot.floor or "Dark")
		Sky.set(shot.sky or "Swamp")
		local at = CFrame.new(0, 0, 0)
		local studs = shot.studs or 40
		local place = Vector3.new(0, shot.height or 9, studs)
		camera.FieldOfView = shot.fov or 70
		camera.CFrame = CFrame.lookAt(place, Vector3.new(0, shot.aim or 6, 0))
		local beast = Stage.beast(at, shot.look)
		local player =
			play(LOOKS[shot.look], folderFor("Shot"), { at = at, low = shot.low == true })
		task.wait(0.3)
		for _, moment in shot.times do
			player.hold(false)
			while player.at < moment do
				local seconds = RunService.RenderStepped:Wait()
				player.advance(
					math.min(seconds, 1 / 30, moment - player.at + 1e-4),
					camera.CFrame.Position
				)
			end
			player.hold(true)
			-- What was asked for has to be drawn before it is announced.
			RunService.RenderStepped:Wait()
			RunService.RenderStepped:Wait()
			count += 1
			show(count)
			task.wait(rest or 0.35)
			show(0)
			RunService.RenderStepped:Wait()
		end
		player.stop()
		beast:Destroy()
	end
	camera.CameraType, camera.FieldOfView = own, ownFov
	showPlayer(true)
	workspace:SetAttribute(BUSY, false)
	return `{count} photos, {camera.ViewportSize.X}x{camera.ViewportSize.Y}`
end

-- Every look on a pad of its own, over and over, for who walks among them.
function Lab.walk(low: boolean?)
	quiet()
	for index, name in ORDER do
		local at = CFrame.new((index - #ORDER / 2) * 60, 0, -60)
		table.insert(asleep, Stage.beast(at, name))
		local function again()
			walkers[index] = play(LOOKS[name], folderFor(name), { at = at, low = low == true })
		end
		again()
	end
	walking = RunService.RenderStepped:Connect(function(seconds: number)
		local eye = workspace.CurrentCamera.CFrame.Position
		for index, one in walkers do
			one.advance(math.min(seconds, 0.1), eye)
			if one.at > one.look.seconds then
				one.stop()
				local at = CFrame.new((index - #ORDER / 2) * 60, 0, -60)
				local name = ORDER[index]
				walkers[index] = play(LOOKS[name], folderFor(name), { at = at, low = low == true })
			end
		end
	end)
end

function Lab.sky(name: string)
	Sky.set(name)
end

function Lab.floor(name: string)
	Stage.floor(name)
end

function Lab.start()
	Lighting.GlobalShadows = true
	Stage.build()
	Sky.set("Swamp")
	Lab.walk()
	workspace:GetAttributeChangedSignal(BUSY):Connect(function()
		if workspace:GetAttribute(BUSY) then
			quiet()
		else
			Lab.walk()
		end
	end)
end

return Lab
