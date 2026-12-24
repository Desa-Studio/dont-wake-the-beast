--!strict
-- SceneryView: what moves in the map without being part of the game (Config/Scenery; spec 003, T033):
-- the giants near the player breathe, something floats in the air of each stage, mist lies on Swamp,
-- butterflies fly over the flowers and curtains of light wave over Frost. One loop, a few times a second, and nothing moves with the effects at their lowest.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local NightLooks = require(ReplicatedStorage.Shared.Config.NightLooks)
local Config = require(ReplicatedStorage.Shared.Config.Scenery)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Airs = require(script.Airs)
local Auroras = require(script.Auroras)
local Butterflies = require(script.Butterflies)

type ClientContext = ClientContext.ClientContext

-- A part of a giant as it is when it does not breathe, from the origin of its piece.
type Still = { read part: BasePart, read size: Vector3, read at: CFrame }
type Giant = { read name: string, read origin: CFrame, read parts: { Still } }

-- LandmarkView tags with it the pieces of Config/Scenery.Breath.
local TAG = "MapGiant"
local FOLDER_NAME = "SceneryViews"
local STEP_SECONDS = 1 / 20

local SceneryView = {}

SceneryView.name = "SceneryView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local giants: { [Instance]: Giant } = {}
local isMoving = true
-- Whether a weather falls, in the place of what floats.
local isAirHushed = false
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
	local moment = ctx.NightControls.moment()
	for _, giant in giants do
		if (giant.origin.Position - place).Magnitude <= Config.BreathReach then
			local breath = Config.Breath[giant.name]
			-- They sleep deeper at night, with the same rhythm.
			local along = AmbienceRules.along(giant.origin.Position.Z)
			local dark = NightRules.darkness(moment, along)
			local swell = 0.5 - 0.5 * math.cos(elapsed * 2 * math.pi / breath.Seconds)
			stretch(giant, breath.Rise * swell * math.lerp(1, NightLooks.DeepBreath, dark))
		end
	end
end

-- Lets the air and the auroras of `stage` be seen, and no other.
local function showStage(stage: string?)
	Airs.show(if isAirHushed then nil else stage)
	Auroras.wave(stage, elapsed)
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
	Airs.follow(place)
	local stage = AmbienceRules.stageAt(place.Z)
	showStage(stage)
	Butterflies.fly(place, stage, elapsed)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function SceneryView.init(context: ClientContext)
	ctx = context
end

-- Moves everything, or with "Low" leaves it still and takes the air and the auroras away.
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

-- Stops what floats in the air while a weather falls, or lets it float again.
function SceneryView.hushAir(isHushed: boolean)
	isAirHushed = isHushed
end

-- Makes the air, the butterflies and the auroras, follows the giants as they are drawn and starts the loop.
function SceneryView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local folder: Folder = connections:Add(Instance.new("Folder"))
	folder.Name = FOLDER_NAME
	folder.Parent = worldRoot
	Airs.build(folder)
	Butterflies.build(folder)
	Auroras.build(folder)
	connections:Add(Auroras.clear)
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), follow)
	connections:Connect(
		CollectionService:GetInstanceRemovedSignal(TAG),
		function(instance: Instance)
			local giant = giants[instance]
			if giant then
				-- Out of sight, not gone: it comes back as tall as it was made.
				stretch(giant, 0)
				giants[instance] = nil
			end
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
