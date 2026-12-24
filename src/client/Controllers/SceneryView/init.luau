--!strict
-- SceneryView: what moves in the map without being part of the game (Config/Scenery; spec 003, T033):
-- the giants near the player breathe, something floats in the air of each stage, mist lies on Swamp,
-- butterflies fly over the flowers and curtains of light wave over Frost. One loop, a few times a second, and nothing moves with the effects at their lowest.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local AmbienceRules = require(ReplicatedStorage.Shared.Rules.AmbienceRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Airs = require(script.Airs)
local Auroras = require(script.Auroras)
local Breath = require(script.Breath)
local Butterflies = require(script.Butterflies)

type ClientContext = ClientContext.ClientContext

-- LandmarkView tags with it the pieces of Config/Scenery.Breath.
local TAG = "MapGiant"
local FOLDER_NAME = "SceneryViews"
local STEP_SECONDS = 1 / 20

local SceneryView = {}

SceneryView.name = "SceneryView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local isMoving = true
-- Whether a weather falls, in the place of what floats.
local isAirHushed = false
local sinceStep, elapsed = 0, 0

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
	local passed = sinceStep
	elapsed += passed
	sinceStep = 0
	local ownPosition = ctx.deps.ownPosition
	local place = if ownPosition then ownPosition() else nil
	if place == nil then
		return
	end
	debug.profilebegin("SceneryView")
	Breath.step(place, passed, ctx.NightControls.moment())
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
		Breath.rest()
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
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), Breath.follow)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), Breath.forget)
	for _, instance in CollectionService:GetTagged(TAG) do
		Breath.follow(instance)
	end
	connections:Connect(frame, step)
end

-- Makes the pieces `names`, which are one giant, breathe as `stir` says, or as they sleep without it; and
-- how much taller than at rest a piece is now (Types/WorldViews).
SceneryView.stir = Breath.stir
SceneryView.liftOf = Breath.liftOf

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.SceneryViewController = SceneryView

return controller
