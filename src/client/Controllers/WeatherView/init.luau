--!strict
-- WeatherView: the weather of the stage the player is in, in its turn (Rules/WeatherRules; spec 007, W1):
-- its light, which AmbienceView lays, what falls round the camera (Layers) and the bow of the shower
-- (Rainbow). It only shows: nothing of the game changes with it. With the effects at their lowest only
-- the light and a few drops are left, and for who asked for less motion, only the light.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Weather = require(ReplicatedStorage.Shared.Config.Weather)
local Looks = require(ReplicatedStorage.Shared.Config.WeatherLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local WeatherRules = require(ReplicatedStorage.Shared.Rules.WeatherRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Layers)
local Rainbow = require(script.Rainbow)

type ClientContext = ClientContext.ClientContext

local NAME = "WeatherView"
local FOLDER_NAME = "WeatherViews"
local STEP_SECONDS = 1 / 20

local changed: Packages.Signal<string?> = Signal.new()

local WeatherView = {}

WeatherView.name = NAME

-- Fires with the weather the player walked into, or that began round them, and with nil when it is over.
WeatherView.Changed = changed

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local isLow = false
local sinceStep = 0
-- The weather there is round the player and how much of it, from 0 to 1.
local kind: Weather.Kind? = nil
local strength = 0
-- What is left of it with what the player carries.
local ease = 1
-- How much of the bow there is, where the camera is and the way it looks, level.
local bow = 0
local eye = Vector3.zero
local ahead = -Vector3.zAxis

-- Moves `value` towards `goal`, `step` at most.
local function near(value: number, goal: number, step: number): number
	return value + math.clamp(goal - value, -step, step)
end

-- The weather of the turn at `place`, on the clock of the night: there is none but by day, nor for who is
-- nowhere.
local function weatherAt(place: Vector3?): (WeatherRules.Weather?, number)
	local night = ctx.NightControls
	local moment = night.moment()
	local now = moment.startsAt - night.toNight()
	local stage: string? = if place then AmbienceRules.stageAt(place.Z) else nil
	if moment.phase ~= "Day" or stage == nil then
		return nil, now
	end
	return WeatherRules.at(now, stage), now
end

-- Finds the camera and which way it looks, level: to the player at `place`, whom it follows.
local function lookTo(place: Vector3)
	local cameraPosition = ctx.deps.cameraPosition
	eye = (if cameraPosition then cameraPosition() else nil) or place
	local line = (place - eye) * Vector3.new(1, 0, 1)
	if line.Magnitude > 1 then
		ahead = line.Unit
	end
end

-- Changes the weather there is for `wanted`, once nothing is left of the last one.
local function turnTo(wanted: Weather.Kind?)
	if wanted ~= kind and strength <= 0 then
		kind = wanted
		bow = 0
		ctx.SceneryView.hushAir(wanted ~= nil)
		changed:Fire(wanted)
	end
end

local function step(seconds: number)
	local ownPosition = ctx.deps.ownPosition
	local place = if ownPosition then ownPosition() else nil
	if place then
		lookTo(place)
	end
	local weather, now = weatherAt(place)
	turnTo(if weather then weather.kind else nil)
	local isSame = weather ~= nil and weather.kind == kind
	local pace = seconds / Looks.CrossSeconds
	strength = near(strength, if weather and isSame then weather.share else 0, pace)
	ease = near(ease, if #ctx.TripControls.cargo() > 0 then Looks.CarryingShare else 1, pace / 2)

	local current = kind
	if current == nil then
		return
	end
	local isStill = CameraShot.isStill()
	Layers.follow(current, eye, ahead)
	Layers.show(current, if isStill then 0 else strength * ease, isLow)
	local isOut = weather ~= nil
		and isSame
		and weather.kind == Weather.Kinds[Looks.Rainbow.Stage]
		and now - weather.startsAt >= Looks.Rainbow.AfterSeconds
	bow = near(bow, if isOut then 1 else 0, seconds / Looks.Rainbow.RiseSeconds)
	Rainbow.show(if isLow or isStill then 0 else math.min(bow, strength))
	local share = strength * ease
	ctx.AmbienceView.setLayer(
		"weather",
		if share > 0 then Looks.Looks[current].Light else nil,
		share
	)
	-- Over, or the player left it: the air of the stage comes back.
	if weather == nil then
		turnTo(nil)
	end
end

-- Stores dependencies and creates state. Must not yield.
function WeatherView.init(context: ClientContext)
	ctx = context
end

-- Makes what every weather needs, once, and starts the loop.
function WeatherView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local folder: Folder = connections:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	folder.Parent = worldRoot
	Layers.build(folder)
	Rainbow.build(folder)
	connections:Connect(frame, function(seconds: number)
		sinceStep += seconds
		if sinceStep >= STEP_SECONDS then
			debug.profilebegin(NAME)
			step(sinceStep)
			sinceStep = 0
			debug.profileend()
		end
	end)
end

-- With "Low" only the light and a few drops are left.
function WeatherView.setDetail(detail: Creature.Detail)
	isLow = detail == "Low"
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.WeatherViewController = WeatherView

return controller
