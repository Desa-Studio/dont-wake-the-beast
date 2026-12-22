--!strict
-- BiomeView: dresses each biome the server tags `Biome` once it is `Built`: the tones of its ground,
-- what grows in its strip, what stands past its walls and the skin of its rocks and its mud
-- (R001-T069, Config/BiomeLooks). It is only to be seen, so it lives on the client: nothing here
-- collides, is replicated or can change a rule. The parts are made a slice of each frame, so a phone
-- keeps its pace while the world fills up; after that, what a beast lies on is hidden (Clearing).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Clearing = require(script.Clearing)
local Plan = require(script.Plan)

type ClientContext = ClientContext.ClientContext

-- A biome that is dressed or waiting to be: where its parts go, what to make and how far that went.
type Entry = { view: Model, made: Plan.Made, nextJob: number, nextStep: number }

local TAG = "Biome"
local BUILT = "Built"
local FOLDER_NAME = "BiomeViews"
-- How long one frame may spend planning the biomes and making their parts.
local SLICE_SECONDS = 0.002
-- How often it looks at where the beasts lie.
local CHECK_SECONDS = 0.5

local BiomeView = {}

BiomeView.name = "BiomeView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local folder: Folder? = nil
local sinceCheck = 0
-- The biomes that are dressed or waiting to be, each with what goes with it.
local dressed: { [Model]: Entry } = {}

-- Makes the part of `job` in `view`.
local function make(job: Plan.Job, view: Model)
	local part = BlockParts.make(job.block, Enum.Material.SmoothPlastic, job.scale)
	part.CFrame = job.at * part.CFrame
	part.CastShadow = false
	part.Parent = view
	if job.thing then
		Clearing.grow(job.thing, part)
	end
	local covered = job.covers
	if covered then
		-- The server's part goes on being there; this client shows its dressing instead.
		covered.LocalTransparencyModifier = 1
	end
end

-- Dresses `model` from now on, if it is a biome that is built and has a look.
local function dress(model: Model)
	local look, root = BiomeLooks[model.Name], folder
	if dressed[model] or look == nil or root == nil or model:GetAttribute(BUILT) ~= true then
		return
	end
	local view = Instance.new("Model")
	view.Name = model.Name
	view.Parent = root
	dressed[model] = { view = view, made = Plan.of(model, look), nextJob = 1, nextStep = 1 }
end

local function track(instance: Instance)
	if instance:IsA("Model") then
		connections:Connect(instance:GetAttributeChangedSignal(BUILT), function()
			dress(instance)
		end)
		dress(instance)
	end
end

local function untrack(instance: Instance)
	local entry = if instance:IsA("Model") then dressed[instance] else nil
	if entry then
		dressed[instance :: Model] = nil
		entry.view:Destroy()
		Clearing.plant(instance :: Model, nil)
	end
end

-- Does the next bit of dressing `model`: makes a part, or plans more of them when none is left.
-- Returns false when it is all done.
local function advance(model: Model, entry: Entry): boolean
	local made = entry.made
	local job, plan = made.jobs[entry.nextJob], made.steps[entry.nextStep]
	if job then
		entry.nextJob += 1
		make(job, entry.view)
	elseif plan then
		entry.nextStep += 1
		plan()
		if entry.nextStep > #made.steps then
			Clearing.plant(model, made.things)
		end
	end
	return job ~= nil or plan ~= nil
end

-- The one loop of the module: plans and makes parts for SLICE_SECONDS while any is left to make, and
-- looks now and then at where the beasts lie.
local function step(seconds: number)
	local clock = ctx.deps.clock
	local deadline = if clock then clock() + SLICE_SECONDS else 0
	debug.profilebegin("BiomeView")
	for model, entry in dressed do
		while (clock == nil or clock() < deadline) and advance(model, entry) do
			continue
		end
	end
	sinceCheck += seconds
	if sinceCheck >= CHECK_SECONDS then
		sinceCheck = 0
		Clearing.check()
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function BiomeView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the decoration, follows the tagged biomes and starts the loop.
function BiomeView.start()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local views: Folder = connections:Add(Instance.new("Folder"))
		views.Name = FOLDER_NAME
		views.Parent = worldRoot
		folder = views
	end
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), track)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), untrack)
	for _, instance in CollectionService:GetTagged(TAG) do
		track(instance)
	end
	local frame = ctx.deps.frame
	if frame then
		connections:Connect(frame, step)
	end
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BiomeViewController = BiomeView

return controller
