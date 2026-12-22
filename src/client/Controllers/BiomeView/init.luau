--!strict
-- BiomeView: dresses each biome the server tags `Biome` once it is `Built`: the tones of its ground,
-- what grows in its strip, what stands past its walls and the skin of its rocks and its mud
-- (R001-T069, Config/BiomeLooks). It is only to be seen, so it lives on the client: nothing here
-- collides, is replicated or can change a rule. The parts are made a slice of each frame, so a phone
-- keeps its pace while the world fills up, and are never touched again.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Plan = require(script.Plan)

type ClientContext = ClientContext.ClientContext

local TAG = "Biome"
local BUILT = "Built"
local FOLDER_NAME = "BiomeViews"
-- How long one frame may spend making parts.
local SLICE_SECONDS = 0.002
-- How much of the light of a gate is taken away: whole, two gates in a row burn to white and hide the
-- biome behind them.
local GATE_FADE = 0.7

local BiomeView = {}

BiomeView.name = "BiomeView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local folder: Folder? = nil
-- The biomes that are dressed or waiting to be, each with what goes with it.
local dressed: { [Model]: { view: Model, jobs: { Plan.Job }, next: number } } = {}

-- Makes the part of `job` in `view`.
local function make(job: Plan.Job, view: Model)
	local part = BlockParts.make(job.block, Enum.Material.SmoothPlastic, job.scale)
	part.CFrame = job.at * part.CFrame
	part.CastShadow = false
	part.Parent = view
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
	local gate = model:FindFirstChild("Gate")
	if gate and gate:IsA("BasePart") then
		gate.LocalTransparencyModifier = GATE_FADE
	end
	dressed[model] = { view = view, jobs = Plan.of(model, look), next = 1 }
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
	end
end

-- The one loop of the module: makes parts for SLICE_SECONDS while any is left to make.
local function step()
	local clock = ctx.deps.clock
	local deadline = if clock then clock() + SLICE_SECONDS else 0
	debug.profilebegin("BiomeView")
	for _, entry in dressed do
		while entry.next <= #entry.jobs do
			make(entry.jobs[entry.next], entry.view)
			entry.next += 1
			if clock and clock() >= deadline then
				break
			end
		end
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
