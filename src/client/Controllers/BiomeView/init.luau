--!strict
-- BiomeView: dresses each biome the server tags `Biome` once it is `Built` and every part of it is
-- here: the pieces of the map over its rocks and its mud, its potholes (Pits) and what grows in its
-- field (Config/BiomeLooks and Config/Landmarks; spec 003 and R001-T069). It is only to be seen, so it
-- lives on the client: nothing here collides, is replicated or can change a rule. It is made from the plaza
-- on, where everybody starts, and a slice of each frame, so a phone keeps its pace while the world fills up; after that, what a beast lies on is
-- hidden (Clearing).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local World = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Clearing = require(script.Clearing)
local Pits = require(script.Pits)
local Plan = require(script.Plan)

type ClientContext = ClientContext.ClientContext

-- A biome that is dressed or waiting to be: where its parts go, what to make and how far that went.
type Entry = { view: Model, made: Plan.Made, late: { Plan.Job } }

local TAG = "Biome"
local BUILT = "Built"
local FOLDER_NAME = "BiomeViews"
-- How long one frame may spend making parts.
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
-- The biomes that are dressed or waiting to be, each with what goes with it, and in the order of the world.
local dressed: { [Model]: Entry } = {}
local ordered: { Entry } = {}

-- Makes the piece of `job` in `view`; nothing, and the server's part stays in sight, when its mesh is
-- not there. Returns whether the job is done: not while the mesh is still on its way.
local function makePiece(job: Plan.Job, view: Model): boolean
	local model = ctx.MapPieceView.make(job.piece)
	if model == nil then
		return not ctx.MapPieceView.isComing(job.piece)
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local fit = job.fit or Vector3.one
			part.Size *= fit
			part.CFrame = job.at * CFrame.new(part.Position * fit)
			if job.thing then
				Clearing.grow(job.thing, part)
			end
		end
	end
	model.WorldPivot = job.at
	model.Parent = view
	ctx.MapPieceView.keep(model, view)
	if job.covers then
		-- The server's part goes on being there; this client shows its piece instead.
		job.covers.LocalTransparencyModifier = 1
	end
	return true
end

local function makeBlock(block: Pits.Block, view: Model)
	local part = Instance.new("Part")
	part.Name = block.name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	if block.unlit then
		-- A dark neon takes no light and no reflection of the sky: it stays black.
		part.Material = Enum.Material.Neon
	else
		part.Material = Enum.Material.Plastic
		part.MaterialVariant = World.StudVariant
	end
	part.Color = block.color
	part.Size = block.size
	part.CFrame = block.at
	part.Parent = view
end

-- Whether the server finished `model` and all its parts got to this client: they come after it does.
local function isWhole(model: Model): boolean
	local built = model:GetAttribute(BUILT)
	return type(built) == "number" and #model:GetChildren() >= built
end

-- Lists again what is in `dressed`, from the plaza on.
local function arrange()
	table.clear(ordered)
	for _, name in WorldLayout.biomes() do
		for model, entry in dressed do
			if model.Name == name then
				table.insert(ordered, entry)
			end
		end
	end
end

-- Dresses `model` from now on, if it is a whole biome that has a look.
local function dress(model: Model)
	local look, root = BiomeLooks[model.Name], folder
	if dressed[model] or look == nil or root == nil or not isWhole(model) then
		return
	end
	local view = Instance.new("Model")
	view.Name = model.Name
	view.Parent = root
	local made = Plan.of(model, look)
	Clearing.plant(model, made.things)
	dressed[model] = { view = view, made = made, late = {} }
	arrange()
end

local function track(instance: Instance)
	if instance:IsA("Model") then
		connections:Connect(instance:GetAttributeChangedSignal(BUILT), function()
			dress(instance)
		end)
		connections:Connect(instance.ChildAdded, function()
			dress(instance)
		end)
		dress(instance)
	end
end

local function untrack(instance: Instance)
	local entry = if instance:IsA("Model") then dressed[instance] else nil
	if entry then
		dressed[instance :: Model] = nil
		arrange()
		entry.view:Destroy()
		Clearing.plant(instance :: Model, nil)
	end
end

-- Makes the next bit of `entry`: its potholes and then its pieces. Those whose mesh is still on its way wait
-- in `late` for the next frame. Returns false when nothing is left for this one.
local function advance(entry: Entry): boolean
	local made = entry.made
	local block = table.remove(made.blocks)
	if block then
		makeBlock(block, entry.view)
		return true
	end
	local job = table.remove(made.jobs)
	if job == nil then
		made.jobs, entry.late = entry.late, made.jobs
		return false
	end
	if not makePiece(job, entry.view) then
		table.insert(entry.late, job)
	end
	return true
end

-- The one loop of the module: makes parts for SLICE_SECONDS while any is left to make, and
-- looks now and then at where the beasts lie.
local function step(seconds: number)
	local clock = ctx.deps.clock
	local deadline = if clock then clock() + SLICE_SECONDS else 0
	if not ctx.MapPieceView.isReady() then
		return
	end
	debug.profilebegin("BiomeView")
	for _, entry in ordered do
		while (clock == nil or clock() < deadline) and advance(entry) do
			continue
		end
	end
	sinceCheck += seconds
	if sinceCheck >= CHECK_SECONDS then
		sinceCheck = 0
		Clearing.check(ctx.deps.creatures, ctx.deps.userId)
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
