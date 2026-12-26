--!strict
-- PenView: draws, on each plot the server tags `Plot`, the beasts of its pen and the coins on it,
-- for the player's own plot and for those whose pen is within Config/World.PenViewDistance of
-- the camera. A plot that goes out of reach gives its drawings and its coins back to a reserve.
-- The plot streams in: a beast is drawn once its stand-in part is there. The beasts stroll about
-- their pen (PenView/Herd); the heaps of coins are PenView/CoinPile, and after a collect the own
-- plate flashes (PenView/PlateFlash).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)
local Film = require(script.Parent.Parent.UI.Hud.Film)
local CoinPile = require(script.CoinPile)
local Herd = require(script.Herd)
local PlateFlash = require(script.PlateFlash)

type ClientContext = ClientContext.ClientContext

-- One tagged plot and what this client draws for it while it is in reach.
type Plot = {
	model: Model,
	index: number,
	layout: WorldLayout.Plot,
	trove: Packages.Trove,
	-- The folder of what is drawn, while the plot is drawn.
	view: Folder?,
	pile: CoinPile.Pile?,
	herd: Herd.Herd?,
	-- Whether the beasts may have changed since they were last drawn.
	dirty: boolean,
	-- The CoinsValue last seen, to tell a collect from a sale or a new beast.
	lastValue: number?,
}

local TAG = "Plot"
local FOLDER_NAME = "PenViews"
local BEASTS_FOLDER = "PenBeasts"

local PenView = {}

PenView.name = "PenView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
local sinceCheck = 0
-- What the settings asked for, maybe before `start`: every pen is drawn by it, whenever it comes.
local detail: Creature.Detail = "High"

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
	local pen = plot.layout.pen
	local reach = WorldConfig.PenViewDistance + if plot.view then WorldConfig.PenViewMargin else 0
	return camera ~= nil and (camera - Vector3.new(pen.x, 0, pen.z)).Magnitude < reach
end

-- Whether the beasts of `plot` stroll: with less detail, only those of the own pen (decision D98).
local function strolls(plot: Plot): boolean
	return detail == "High" or isOwn(plot)
end

-- How long the beasts of `plot` go without moving, by how far its pen is from the camera: nothing
-- when it is close.
local function waitOf(plot: Plot, camera: Vector3?): number
	if camera == nil then
		return 0
	end
	local layout = plot.layout
	local off = Vector3.new(
		math.max(0, math.abs(camera.X - layout.pen.x) - layout.penSize.x / 2),
		camera.Y,
		math.max(0, math.abs(camera.Z - layout.pen.z) - layout.penSize.z / 2)
	)
	local studs = off.Magnitude
	if studs <= PenWalk.CloseStuds then
		return 0
	end
	return if studs <= PenWalk.NearStuds then PenWalk.NearSeconds else BeastLook.ViewCheckSeconds
end

-- The clock the client shares with the server, or nil without one.
local function sharedNow(): number?
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else nil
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
	return EconomyRules.accrued({ value = value, at = at, rate = rate }, sharedNow() or at)
end

local function draw(plot: Plot, root: Folder)
	local view = Instance.new("Folder")
	view.Name = `Plot{plot.index}`
	local beasts = Instance.new("Folder")
	beasts.Name = "Beasts"
	beasts.Parent = view
	plot.herd = Herd.new(plot.index, beasts, ctx)
	local plate = plot.layout.plate
	-- The heap stands behind the collect plate, beside the pen, and never reaches over either.
	local base = CFrame.new(plate.center.x, 0, plate.center.z + plate.size.z / 2 + CoinPile.Reach)
	plot.pile = CoinPile.new("Pile", base, view)
	view.Parent = root
	plot.view = view
	plot.dirty = true
end

local function drop(plot: Plot)
	if plot.herd then
		Herd.release(plot.herd)
		plot.herd = nil
	end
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
		PlateFlash.play(plot.layout.plate)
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
		layout = WorldLayout.plot(index),
		trove = Trove.new(),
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

-- Draws the beasts whose stand-ins are on the plot now.
local function drawBeasts(plot: Plot, herd: Herd.Herd)
	-- One that gets up in the bed is not in the pen before it leaps there: until then, it looks again.
	local rising = ctx.BedView.rising(plot.index)
	plot.dirty = rising ~= nil
	local stands = plot.model:FindFirstChild(BEASTS_FOLDER)
	Herd.match(
		herd,
		if stands then stands:GetChildren() else {},
		if strolls(plot) then sharedNow() else nil,
		{ rising = rising, leapt = ctx.BedView.takeLeap(plot.index) }
	)
end

-- Draws what is in reach and drops what is not, a few times per second.
local function check(root: Folder, camera: Vector3?)
	for _, plot in plots do
		if inReach(plot, camera) then
			if plot.view == nil then
				draw(plot, root)
			end
			if plot.herd then
				Herd.refresh(plot.herd)
				-- The server may tell of one that woke up after the pen was drawn.
				if plot.dirty or ctx.BedView.rising(plot.index) then
					drawBeasts(plot, plot.herd)
				end
			end
			local pile = assert(plot.pile, "PenView: a drawn plot has a pile")
			CoinPile.set(pile, coinsNow(plot.model))
			-- A film says its own number.
			pile.gui.Enabled = not Film.isPlaying()
		elseif plot.view then
			drop(plot)
		end
	end
end

-- The one loop of the module: what is in reach a few times per second, the herds, the heaps and the
-- flash every frame.
local function step(seconds: number)
	debug.profilebegin("PenView")
	sinceCheck += seconds
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	local root, now = folder, sharedNow()
	if root and sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		check(root, camera)
	end
	for _, plot in plots do
		local isFar = false
		if plot.herd and now then
			local pace = { walks = strolls(plot), wait = waitOf(plot, camera) }
			Herd.step(plot.herd, seconds, now, pace)
			isFar = pace.wait > PenWalk.NearSeconds
		end
		if plot.pile then
			CoinPile.step(plot.pile, seconds, not isFar)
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

-- The beasts with a mutation that are drawn in a pen now.
function PenView.mutants(): { WorldViews.PenMutant }
	local found: { WorldViews.PenMutant } = {}
	for _, plot in plots do
		if plot.herd then
			Herd.addMutants(plot.herd, found)
		end
	end
	return found
end

-- How much of the pens shows from now on (decision D98): with `Low`, the beasts of the other pens
-- stand still, also in those drawn later, and the own plate flashes without halo or sparks.
function PenView.setDetail(wanted: Creature.Detail)
	detail = wanted
	PlateFlash.setDetail(wanted)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PenViewController = PenView

return controller
