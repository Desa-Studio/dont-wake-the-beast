--!strict
-- PenView: draws, on each plot the server tags `Plot`, the beasts of its pen and the coins on it,
-- for the player's own plot and for those whose pen is within Config/World.PenViewDistance of
-- the camera. A plot that goes out of reach gives its drawings and its coins back to a reserve.
-- The plot streams in: a beast is drawn once its stand-in part is there. After a collect, the
-- own plate flashes (PenView/PlateFlash); the heaps of coins are PenView/CoinPile.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local CoinPile = require(script.CoinPile)
local PlateFlash = require(script.PlateFlash)

type ClientContext = ClientContext.ClientContext

-- One tagged plot and what this client draws for it while it is in reach.
type Plot = {
	model: Model,
	index: number,
	trove: Packages.Trove,
	-- The folder of what is drawn, while the plot is drawn.
	view: Folder?,
	pile: CoinPile.Pile?,
	-- The drawing of each stand-in part of a beast.
	drawings: { [BasePart]: Model },
	-- Whether the beasts may have changed since they were last drawn.
	dirty: boolean,
	-- The CoinsValue last seen, to tell a collect from a sale or a new beast.
	lastValue: number?,
}

local TAG = "Plot"
local FOLDER_NAME = "PenViews"
local BEASTS_FOLDER = "PenBeasts"
-- The heap of coins stands this far behind the collect plate, beside the pen.
local PILE_BEHIND_PLATE = 3

local PenView = {}

PenView.name = "PenView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
-- Drawings no plot shows, by species, mutation and size, out of the world.
local spareDrawings: { [string]: { Model } } = {}
local sinceCheck = 0
-- What the settings asked for. Nothing reads it until R001-T112.
local _detail: Creature.Detail = "High"

local function numberAttribute(model: Model, name: string): number?
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

local function isOwn(plot: Plot): boolean
	return numberAttribute(plot.model, "OwnerUserId") == ctx.deps.userId
end

-- Whether `plot` is drawn now: it has an owner, and it is the player's own or near the camera.
-- A plot already drawn stays drawn until PenViewMargin past the reach.
local function inReach(plot: Plot, camera: Vector3?): boolean
	if numberAttribute(plot.model, "OwnerUserId") == nil then
		return false
	end
	if isOwn(plot) then
		return true
	end
	local pen = WorldLayout.plot(plot.index).pen
	local reach = WorldConfig.PenViewDistance + if plot.view then WorldConfig.PenViewMargin else 0
	return camera ~= nil and (camera - Vector3.new(pen.x, 0, pen.z)).Magnitude < reach
end

local function drawingKey(part: BasePart): string
	local size = part:GetAttribute(CreatureView.SizeAttribute)
	return `{part:GetAttribute("Species")}|{part:GetAttribute("Mutation")}|{size}`
end

-- A drawing of the beast `part` stands for, from the spares or new.
local function takeDrawing(part: BasePart): Model
	local spares = spareDrawings[drawingKey(part)]
	local spare = if spares then table.remove(spares) else nil
	if spare then
		return spare
	end
	local species, mutation = part:GetAttribute("Species"), part:GetAttribute("Mutation")
	local size = part:GetAttribute(CreatureView.SizeAttribute)
	return ctx.BeastView.buildDrawing({
		name = "PenBeast",
		species = if type(species) == "string" then species else nil,
		mutation = if type(mutation) == "string" then mutation else nil,
		size = if type(size) == "string" then size else nil,
	})
end

local function spareDrawing(part: BasePart, drawing: Model)
	drawing.Parent = nil
	local key = drawingKey(part)
	local spares = spareDrawings[key] or {}
	spareDrawings[key] = spares
	table.insert(spares, drawing)
end

-- Draws the beasts whose stand-ins are on the plot now and spares the rest.
local function drawBeasts(plot: Plot, view: Folder)
	plot.dirty = false
	local beasts = view:FindFirstChild("Beasts")
	local stands = plot.model:FindFirstChild(BEASTS_FOLDER)
	for part, drawing in plot.drawings do
		if part.Parent == nil or part.Parent ~= stands then
			plot.drawings[part] = nil
			spareDrawing(part, drawing)
		end
	end
	for _, part in if stands and beasts then stands:GetChildren() else {} do
		if part:IsA("BasePart") and plot.drawings[part] == nil then
			local drawing = takeDrawing(part)
			drawing:PivotTo(part.CFrame)
			drawing.Parent = beasts
			plot.drawings[part] = drawing
		end
	end
end

-- The coins on the plot now, on the clock the client shares with the server.
local function coinsNow(model: Model): number
	local value, at, rate =
		numberAttribute(model, "CoinsValue"),
		numberAttribute(model, "CoinsAt"),
		numberAttribute(model, "CoinsRate")
	if value == nil or at == nil or rate == nil then
		return 0
	end
	local serverTime = ctx.deps.serverTime
	local now = if serverTime then serverTime() else at
	return EconomyRules.accrued({ value = value, at = at, rate = rate }, now)
end

local function draw(plot: Plot, root: Folder): Folder
	local view = Instance.new("Folder")
	view.Name = `Plot{plot.index}`
	local beasts = Instance.new("Folder")
	beasts.Name = "Beasts"
	beasts.Parent = view
	local plate = WorldLayout.plot(plot.index).plate
	local base =
		CFrame.new(plate.center.x, 0, plate.center.z + plate.size.z / 2 + PILE_BEHIND_PLATE)
	plot.pile = CoinPile.new("Pile", base, view)
	view.Parent = root
	plot.view = view
	plot.dirty = true
	return view
end

local function drop(plot: Plot)
	for part, drawing in plot.drawings do
		spareDrawing(part, drawing)
	end
	table.clear(plot.drawings)
	if plot.pile then
		CoinPile.release(plot.pile)
		plot.pile = nil
	end
	if plot.view then
		plot.view:Destroy()
		plot.view = nil
	end
end

-- Flashes the own plate when the coins on the own pen went down: a collect took them.
local function onCoins(plot: Plot)
	local value = numberAttribute(plot.model, "CoinsValue")
	local last = plot.lastValue
	plot.lastValue = value
	if value and last and value < last and isOwn(plot) then
		PlateFlash.play(WorldLayout.plot(plot.index).plate)
	end
end

-- Whether `index` is the number of a plot of WorldLayout.
local function isPlotIndex(index: unknown): boolean
	return type(index) == "number"
		and index % 1 == 0
		and index >= 1
		and index <= WorldConfig.PlotCount
end

local function track(instance: Instance)
	local index = instance:GetAttribute("PlotIndex")
	if not instance:IsA("Model") or plots[instance] or not isPlotIndex(index) then
		return
	end
	assert(type(index) == "number", "PenView: isPlotIndex checked the index")
	local plot: Plot = {
		model = instance,
		index = index,
		trove = Trove.new(),
		drawings = {},
		dirty = true,
		lastValue = numberAttribute(instance, "CoinsValue"),
	}
	plots[instance] = plot
	local function markDirty()
		plot.dirty = true
	end
	plot.trove:Connect(instance.DescendantAdded, markDirty)
	plot.trove:Connect(instance.DescendantRemoving, markDirty)
	plot.trove:Connect(instance:GetAttributeChangedSignal("CoinsValue"), function()
		onCoins(plot)
	end)
end

local function untrack(instance: Instance)
	local plot = if instance:IsA("Model") then plots[instance] else nil
	if plot then
		plots[plot.model] = nil
		drop(plot)
		plot.trove:Destroy()
	end
end

-- Draws what is in reach and drops what is not, a few times per second.
local function check(root: Folder)
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	for _, plot in plots do
		if inReach(plot, camera) then
			local view = plot.view or draw(plot, root)
			if plot.dirty then
				drawBeasts(plot, view)
			end
			CoinPile.set(
				assert(plot.pile, "PenView: a drawn plot has a pile"),
				coinsNow(plot.model)
			)
		elseif plot.view then
			drop(plot)
		end
	end
end

-- The one loop of the module: what is in reach a few times per second, the heaps and the flash
-- every frame.
local function step(seconds: number)
	debug.profilebegin("PenView")
	sinceCheck += seconds
	local root = folder
	if root and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		check(root)
	end
	for _, plot in plots do
		if plot.pile then
			CoinPile.step(plot.pile, seconds)
		end
	end
	PlateFlash.step(seconds)
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function PenView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the drawings, follows the tagged plots and starts the loop.
function PenView.start()
	local worldRoot = ctx.deps.worldRoot
	if worldRoot then
		local views: Folder = connections:Add(Instance.new("Folder"))
		views.Name = FOLDER_NAME
		views.Parent = worldRoot
		folder = views
		PlateFlash.mount(views, connections)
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

-- How much of the pens shows from now on (decision D98): kept, and nothing else until R001-T112.
function PenView.setDetail(detail: Creature.Detail)
	_detail = detail
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PenViewController = PenView

return controller
