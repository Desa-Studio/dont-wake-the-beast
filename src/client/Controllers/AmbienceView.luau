--!strict
-- AmbienceView: gives each stage of the map its light (Config/Ambience, decision D13 of spec 003), on
-- this client alone: it changes over a couple of seconds when its player walks through a gate, from the
-- light there is at that moment, so going in and out at once never leaves it halfway. In the base it is
-- the light of the place, read when the client starts. Over all of them falls the night (spec 007, J1):
-- it gets dark where the player is once the edge of the dark gets there, with its stars. It is the only
-- one that writes on Lighting: the others lay their light through setLayer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Ambience)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)

type ClientContext = ClientContext.ClientContext
type Light = Config.Ambience

-- How often it looks at where the player is, in seconds.
local CHECK_SECONDS = 0.25
local WHITE = Color3.new(1, 1, 1)
-- The layers from the lowest: the night goes over all.
local LAYERS: { WorldViews.AmbienceLayer } = {
	"weather",
	"hour",
	"giant",
	"omen",
	"dusk",
	"night",
}
table.freeze(LAYERS)

local AmbienceView = {}

AmbienceView.name = "AmbienceView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local lighting: Lighting? = nil
-- What setDetail said last: SettingsControls starts before this and says it once.
local hasShadows = true
local air: Atmosphere? = nil
local grade: ColorCorrectionEffect? = nil
local sky: Sky? = nil
-- The light of the base, the one there is now and the change on its way: from which light, to which,
-- and how much of it went by.
local home: Light? = nil
local now: Light? = nil
-- The pictures the sky wears.
local shown: Config.Skybox? = nil
local from: Light? = nil
local target: Light? = nil
local share = 1
local sinceCheck = 0
-- How far along the map the player is, for the night.
local along = 0
-- What lies over the light of the place, and whether any of it changed since it was shown.
local layers: { [string]: { look: Light, share: number } } = {}
local isStale = false

local function read(place: Lighting, atmosphere: Atmosphere): Light
	return {
		ClockTime = place.ClockTime,
		Brightness = place.Brightness,
		Ambient = place.Ambient,
		OutdoorAmbient = place.OutdoorAmbient,
		Shift = place.ColorShift_Top,
		Density = atmosphere.Density,
		Haze = atmosphere.Haze,
		Air = atmosphere.Color,
		Decay = atmosphere.Decay,
		Tint = WHITE,
		Saturation = 0,
		Sky = Config.HomeSky,
	}
end

local function dress(box: Sky, pictures: Config.Skybox)
	box.SkyboxFt, box.SkyboxBk = pictures.Side, pictures.Side
	box.SkyboxLf, box.SkyboxRt = pictures.Side, pictures.Side
	box.SkyboxUp, box.SkyboxDn = pictures.Up, pictures.Down
end

-- Puts `light` on the place.
local function paint(light: Light)
	if sky and shown ~= light.Sky then
		shown = light.Sky
		dress(sky, light.Sky)
	end
	if lighting and air and grade then
		lighting.ClockTime = light.ClockTime
		lighting.Brightness = light.Brightness
		lighting.Ambient = light.Ambient
		lighting.OutdoorAmbient = light.OutdoorAmbient
		lighting.ColorShift_Top = light.Shift
		air.Density = light.Density
		air.Haze = light.Haze
		air.Color = light.Air
		air.Decay = light.Decay
		grade.TintColor = light.Tint
		grade.Saturation = light.Saturation
	end
	if sky then
		sky.StarCount = light.Stars or 0
	end
end

-- Shows the light of the place with every layer over it.
local function show()
	local light = now
	if light == nil then
		return
	end
	for _, name in LAYERS do
		local layer = layers[name]
		if layer then
			light = AmbienceRules.under(light, layer.look, layer.share)
		end
	end
	paint(light)
end

-- Turns to the light of where the player is; without a character, it stays.
local function look()
	local ownPosition = ctx.deps.ownPosition
	local position = if ownPosition then ownPosition() else nil
	if position == nil then
		return
	end
	along = AmbienceRules.along(position.Z)
	local stage = AmbienceRules.stageAt(position.Z)
	local wanted = if stage then Config.Stages[stage] or home else home
	if wanted ~= target then
		from, target, share = now, wanted, 0
	end
end

local function step(seconds: number)
	debug.profilebegin("AmbienceView")
	sinceCheck += seconds
	if sinceCheck >= CHECK_SECONDS then
		sinceCheck = 0
		look()
	end
	local moment = ctx.NightControls.moment()
	-- The same before every night: which one comes is told once it falls.
	AmbienceView.setLayer("dusk", Config.Dusk, NightRules.dusk(moment))
	AmbienceView.setLayer(
		"night",
		if moment.kind == "Golden" then Config.GoldenNight else Config.Night,
		NightRules.darkness(moment, along)
	)
	local isTurning = share < 1
	if isTurning and from and target then
		share = math.min(1, share + seconds / Config.Seconds)
		now = if share < 1 then AmbienceRules.between(from, target, share) else target
	end
	if isTurning or isStale then
		isStale = false
		show()
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function AmbienceView.init(context: ClientContext)
	ctx = context
end

-- Reads the light of the place and starts the loop. Without Lighting or its air it does nothing.
function AmbienceView.start()
	local place, frame = ctx.deps.lighting, ctx.deps.frame
	local atmosphere = place and place:FindFirstChildOfClass("Atmosphere")
	if place == nil or atmosphere == nil or frame == nil then
		return
	end
	local effect: ColorCorrectionEffect = connections:Add(Instance.new("ColorCorrectionEffect"))
	effect.Name = "StageGrade"
	effect.Parent = place
	local box: Sky = connections:Add(Instance.new("Sky"))
	box.Name = "StageSky"
	box.StarCount = 0
	box.SunAngularSize = 14
	box.Parent = place
	lighting, air, grade, sky = place, atmosphere, effect, box
	place.GlobalShadows = hasShadows
	local light = read(place, atmosphere)
	home, target, now = light, light, light
	show()
	connections:Connect(frame, step)
end

-- Lays `part`, from 0 to 1, of `light` over that of the place as the layer `name`, or takes it away
-- without one (Types/WorldViews). It shows in the next frame.
function AmbienceView.setLayer(name: WorldViews.AmbienceLayer, light: Light?, part: number)
	local layer = layers[name]
	if light == nil or part <= 0 then
		isStale = isStale or layer ~= nil
		layers[name] = nil
	elseif layer == nil then
		layers[name] = { look = light, share = part }
		isStale = true
	elseif layer.look ~= light or layer.share ~= part then
		layer.look, layer.share = light, part
		isStale = true
	end
end

-- With "Low" nothing casts a shadow.
function AmbienceView.setDetail(detail: Creature.Detail)
	hasShadows = detail ~= "Low"
	if lighting then
		lighting.GlobalShadows = hasShadows
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.AmbienceViewController = AmbienceView

return controller
