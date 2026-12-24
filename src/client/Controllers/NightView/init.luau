--!strict
-- NightView: what the night looks like in the world besides its light, which is of AmbienceView (spec 007,
-- J1): the edge of the dark and of the dawn that crosses the map (Edge), the fireflies round the player and
-- the glow of the sleeping beasts (Glows). With the effects at their lowest there is none of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Looks = require(ReplicatedStorage.Shared.Config.NightLooks)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local NightTypes = require(ReplicatedStorage.Shared.Types.Night)
local Edge = require(script.Edge)
local Glows = require(script.Glows)

type ClientContext = ClientContext.ClientContext

local NAME = "NightView"
local FOLDER_NAME = "NightViews"

local NightView = {}

NightView.name = NAME

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local isShown = true
local air: Part? = nil
local fireflies: ParticleEmitter? = nil
local sinceCheck = 0

local function unseenPart(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = size
	part.Parent = parent
	return part
end

local function buildFireflies(parent: BasePart): ParticleEmitter
	local look = Looks.Fireflies
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Fireflies"
	emitter.Enabled = false
	emitter.Texture = look.Texture
	emitter.Color = look.Color
	emitter.Rate = look.Rate
	emitter.Lifetime = NumberRange.new(look.Life * 0.6, look.Life)
	emitter.Speed = NumberRange.new(look.Speed * 0.4, look.Speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(look.Size)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = parent
	return emitter
end

-- Follows the player with the fireflies, which are out in the warning and at night.
local function showFireflies(moment: NightTypes.Moment, isNight: boolean)
	local emitter, box = fireflies, air
	if emitter == nil or box == nil then
		return
	end
	local ownPosition = ctx.deps.ownPosition
	local place = if ownPosition then ownPosition() else nil
	local isOut = isShown and not CameraShot.isStill() and (isNight or moment.phase == "Warning")
	emitter.Enabled = isOut and place ~= nil
	if place and isOut then
		box.Position = place + Vector3.new(0, Looks.Fireflies.Box.Y / 2, 0)
		-- What night it is, is only known once it falls.
		local isGolden = isNight and moment.kind == "Golden"
		emitter.Color = if isGolden then Looks.Fireflies.Golden else Looks.Fireflies.Color
	end
end

-- Takes out of `beasts` every one that is no stray, in place.
local function keepStrays(beasts: { ClientContext.NearBeast })
	for index = #beasts, 1, -1 do
		if beasts[index].stray == nil then
			table.remove(beasts, index)
		end
	end
end

-- Lights the beasts that sleep near the camera at night, and by day only the strays.
local function showGlows(moment: NightTypes.Moment, isNight: boolean)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local look = Looks.Glow
	local beasts = if camera and isShown then ctx.BeastView.sleepingNear(look.Reach) else {}
	if not isNight then
		keepStrays(beasts)
	end
	Glows.show(
		beasts,
		camera or Vector3.zero,
		if moment.kind == "Golden" then look.Golden else look.Color
	)
end

-- The one loop of the module: the edge moves every frame, the rest a few times per second.
local function step(seconds: number)
	debug.profilebegin(NAME)
	local moment = ctx.NightControls.moment()
	local edge = if isShown and not CameraShot.isStill() then NightRules.edge(moment) else nil
	Edge.show(edge, moment.phase == "Dawn")
	sinceCheck += seconds
	if sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		local isNight = moment.phase == "Falling" or moment.phase == "Deep"
		showFireflies(moment, isNight)
		showGlows(moment, isNight)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function NightView.init(context: ClientContext)
	ctx = context
end

-- Makes what the night needs, once, and starts the loop.
function NightView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local folder: Folder = connections:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	folder.Parent = worldRoot
	local box = unseenPart("Air", Looks.Fireflies.Box, folder)
	air, fireflies = box, buildFireflies(box)
	Glows.build(unseenPart("Beasts", Vector3.one, folder))
	Edge.build(folder)
	connections:Add(Edge.clear)
	connections:Add(Glows.clear)
	connections:Connect(frame, step)
end

-- With "Low" there is nothing but the light, the clock and the words.
function NightView.setDetail(detail: Creature.Detail)
	isShown = detail ~= "Low"
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.NightViewController = NightView

return controller
