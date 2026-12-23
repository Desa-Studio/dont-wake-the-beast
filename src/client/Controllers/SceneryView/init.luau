--!strict
-- SceneryView: what moves in the map without being part of the game (Config/Scenery; spec 003, T033):
-- the giants near the player breathe, something floats in the air of each stage, mist lies on Swamp,
-- butterflies fly over the flowers and ribbons of light wave over Frost. One loop, a few times a second, and nothing moves with the effects at their lowest.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Scenery)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Butterflies = require(script.Butterflies)

type ClientContext = ClientContext.ClientContext

-- A part of a giant as it is when it does not breathe, from the origin of its piece.
type Still = { read part: BasePart, read size: Vector3, read at: CFrame }
type Giant = { read name: string, read origin: CFrame, read parts: { Still } }
-- A ribbon and its two ends.
type Ribbon = { read beam: Beam, read phase: number }

-- LandmarkView tags with it the pieces of Config/Scenery.Breath.
local TAG = "MapGiant"
local FOLDER_NAME = "SceneryViews"
local STEP_SECONDS = 1 / 20
local TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local MIST_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
-- The box round the player where things float, and how high over them its middle is.
local AIR_BOX, AIR_UP = Vector3.new(150, 40, 150), 14
-- The slab where the mist lies.
local MIST_BOX = Vector3.new(170, 1, 170)
-- How far the middle of a ribbon waves, in studs, and the seconds it takes.
local WAVE, WAVE_SECONDS = 70, 14
local MIST_THROUGH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.4, 0.86),
	NumberSequenceKeypoint.new(1, 1),
})
local THROUGH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.25, 0.55),
	NumberSequenceKeypoint.new(0.7, 0.5),
	NumberSequenceKeypoint.new(1, 1),
})

local SceneryView = {}

SceneryView.name = "SceneryView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local giants: { [Instance]: Giant } = {}
local ribbons: { [string]: { Ribbon } } = {}
local box: Part? = nil
local floor: Part? = nil
-- What floats, each with the stage it belongs to.
local emitters: { { read stage: string, read emitter: ParticleEmitter } } = {}
local isMoving = true
local sinceStep, elapsed = 0, 0

local function follow(instance: Instance)
	if not instance:IsA("Model") or Config.Breath[instance.Name] == nil then
		return
	end
	local origin, parts = instance.WorldPivot, {}
	for _, child in instance:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(parts, {
				part = child,
				size = child.Size,
				at = origin:ToObjectSpace(child.CFrame),
			})
		end
	end
	giants[instance] = { name = instance.Name, origin = origin, parts = parts }
end

-- Draws `giant` with `rise` more of its height, its feet where they are.
local function stretch(giant: Giant, rise: number)
	local tall = Vector3.new(1, 1 + rise, 1)
	for _, still in giant.parts do
		still.part.Size = still.size * tall
		still.part.CFrame = giant.origin * CFrame.new(still.at.Position * tall) * still.at.Rotation
	end
end

local function breathe(place: Vector3)
	for _, giant in giants do
		if (giant.origin.Position - place).Magnitude <= Config.BreathReach then
			local breath = Config.Breath[giant.name]
			local swell = 0.5 - 0.5 * math.cos(elapsed * 2 * math.pi / breath.Seconds)
			stretch(giant, breath.Rise * swell)
		end
	end
end

-- Lets the air and the ribbons of `stage` be seen, and no other.
local function showStage(stage: string?)
	for _, entry in emitters do
		entry.emitter.Enabled = entry.stage == stage
	end
	for name, some in ribbons do
		for _, ribbon in some do
			ribbon.beam.Enabled = name == stage
			local wave = math.sin(elapsed * 2 * math.pi / WAVE_SECONDS + ribbon.phase)
			ribbon.beam.CurveSize0 = WAVE * wave
			ribbon.beam.CurveSize1 = -WAVE * math.cos(elapsed * 1.7 / WAVE_SECONDS + ribbon.phase)
		end
	end
end

local function step(seconds: number)
	sinceStep += seconds
	if not isMoving or sinceStep < STEP_SECONDS then
		return
	end
	elapsed += sinceStep
	sinceStep = 0
	local ownPosition = ctx.deps.ownPosition
	local place = if ownPosition then ownPosition() else nil
	if place == nil then
		return
	end
	debug.profilebegin("SceneryView")
	breathe(place)
	if box then
		box.Position = place + Vector3.new(0, AIR_UP, 0)
	end
	if floor then
		floor.Position = Vector3.new(place.X, MIST_BOX.Y, place.Z)
	end
	local stage = AmbienceRules.stageAt(place.Z)
	showStage(stage)
	Butterflies.fly(place, stage, elapsed)
	debug.profileend()
end

local function buildAir(name: string, air: Config.Air, parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Enabled = false
	emitter.Texture = TEXTURE
	emitter.Color = air.Colors
	emitter.LightEmission = air.Glow
	emitter.LightInfluence = 1 - air.Glow
	emitter.Size = NumberSequence.new(air.Size)
	emitter.Transparency = THROUGH
	emitter.Rate = air.Rate
	emitter.Lifetime = NumberRange.new(air.Life * 0.7, air.Life)
	emitter.Speed = NumberRange.new(air.Speed * 0.4, air.Speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = air.Pull
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = parent
	table.insert(emitters, { stage = name, emitter = emitter })
	return emitter
end

local function buildRibbon(aurora: Config.Aurora, phase: number, parent: BasePart): Ribbon
	local ends: { Attachment } = {}
	for _, at in { aurora.From, aurora.To } do
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = at
		attachment.Parent = parent
		attachment.WorldPosition = at
		table.insert(ends, attachment)
	end
	local beam = Instance.new("Beam")
	beam.Enabled = false
	beam.Attachment0, beam.Attachment1 = ends[1], ends[2]
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 24
	beam.Width0, beam.Width1 = aurora.Width, aurora.Width * 0.7
	beam.Color = aurora.Colors
	beam.Transparency = THROUGH
	beam.Parent = parent
	return { beam = beam, phase = phase }
end

local function unseenPart(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = parent
	return part
end

-- Stores dependencies and creates state. Must not yield.
function SceneryView.init(context: ClientContext)
	ctx = context
end

-- Moves everything, or with "Low" leaves it still and takes the air and the ribbons away.
function SceneryView.setDetail(detail: Creature.Detail)
	isMoving = detail ~= "Low"
	if not isMoving then
		for _, giant in giants do
			stretch(giant, 0)
		end
		showStage(nil)
		Butterflies.fly(Vector3.zero, nil, elapsed)
	end
end

-- Makes the air and the ribbons, follows the giants as they are drawn and starts the loop.
function SceneryView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local folder: Folder = connections:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	folder.Parent = worldRoot
	local around = unseenPart("Air", AIR_BOX, folder)
	for name, air in Config.Airs do
		buildAir(name, air, around)
	end
	box = around
	local ground = unseenPart("Mist", MIST_BOX, folder)
	for name, mist in Config.Mists do
		local emitter = buildAir(name, mist, ground)
		emitter.Texture = MIST_TEXTURE
		emitter.Transparency = MIST_THROUGH
	end
	floor = ground
	Butterflies.build(folder)
	for name, some in Config.Auroras do
		local anchor = unseenPart(name, Vector3.one, folder)
		ribbons[name] = {}
		for index, aurora in some do
			table.insert(ribbons[name], buildRibbon(aurora, index * 2, anchor))
		end
	end
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), follow)
	connections:Connect(
		CollectionService:GetInstanceRemovedSignal(TAG),
		function(instance: Instance)
			giants[instance] = nil
		end
	)
	for _, instance in CollectionService:GetTagged(TAG) do
		follow(instance)
	end
	connections:Connect(frame, step)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.SceneryViewController = SceneryView

return controller
