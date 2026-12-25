--!strict
-- BedView: draws the Dream Bed of each plot the server tags `Plot` and the beast its owner sent to sleep in it,
-- which the server writes on the model (Naps; spec 010, P). When one that slept to the end leaves the bed,
-- everybody near sees its morning, and only then does PenView draw it in the pen.
local CollectionService = game:GetService("CollectionService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FirstCover = require(ReplicatedFirst.First.FirstCover)
local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local PlotLookRules = require(ReplicatedStorage.Shared.Rules.PlotLookRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)
local Bedding = require(script.Bedding)
local Letters = require(script.Letters)
local Naps = require(script.Naps)
local Sign = require(script.Sign)
local Sleeper = require(script.Sleeper)

type ClientContext = ClientContext.ClientContext

-- One tagged plot, its bed and who is in it.
type Plot = {
	read model: Model,
	read index: number,
	read place: CFrame,
	read color: Color3,
	read trove: Packages.Trove,
	read home: Folder,
	-- The wood, and the open blanket on it while nobody lies there.
	read frame: Model,
	read blanket: Model,
	read lamp: PointLight,
	-- What a tap on the bed hits.
	read tap: ClickDetector,
	read sign: Sign.Sign,
	owner: number?,
	nap: BedRules.Nap?,
	sleeper: Sleeper.Sleeper?,
	-- Whether its bed had somebody since the player came, and how long, in seconds, the one that woke up while
	-- they were away has waited to be seen.
	hadNap: boolean,
	waited: number?,
}

local SCOPE = "BedView"
local TAG = "Plot"
local FOLDER_NAME = "BedViews"
-- What shows as far as a bed does: the pen it belongs to.
local PEN = "Pen"
local NORMAL = "Normal"
-- How long who leapt into the pen waits there for PenView to draw it.
local LANDED_SECONDS = 1
-- How long who woke up while the player was away waits to be seen, at most.
local WAIT_SECONDS = 90

local BedView = {}

BedView.name = SCOPE

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
local sinceCheck = 0
-- Whether the player asked for few effects (D98 of spec 001): no light then, and letters that stay still.
local isLow = false
-- Whether the cover of the start is gone.
local isUncovered = false

-- The clock the client shares with the server.
local function now(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else 0
end

-- How far the camera is from the bed of `plot`, in studs; nothing without a camera.
local function distance(plot: Plot): number
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	return if camera then (camera - plot.place.Position).Magnitude else 0
end

local function isOwn(plot: Plot): boolean
	return plot.owner ~= nil and plot.owner == ctx.deps.userId
end

local function isRising(plot: Plot): boolean
	return plot.sleeper ~= nil and plot.sleeper.morning ~= nil
end

-- Whether who got up on `plot` is in the pen already.
local function hasLanded(plot: Plot): boolean
	local sleeper = plot.sleeper
	return sleeper ~= nil and (sleeper.morning or 0) >= Bed.Morning.Seconds
end

local function empty(plot: Plot)
	if plot.sleeper then
		Sleeper.destroy(plot.sleeper)
		plot.sleeper = nil
		plot.blanket.Parent = plot.frame
	end
end

-- Has the beast that slept to the end get up before whoever is near enough to see it.
local function greet(plot: Plot)
	local sleeper = plot.sleeper
	if sleeper == nil or CameraShot.isStill() then
		empty(plot)
		return
	end
	Sleeper.wake(sleeper, ctx.BeastView)
	ctx.Effects.cheer(plot.place * CFrame.new(0, Bed.Top + Bed.Most.Y, 0), plot.color)
end

-- Reads who owns `plot` and who sleeps in it, and what that changes.
local function read(plot: Plot)
	local owner, nap = Naps.ownerOf(plot.model), Naps.of(plot.model)
	local before = plot.nap
	local isSameOwner = owner == plot.owner
	plot.owner = owner
	if Naps.isSame(nap, before) and isSameOwner then
		return
	end
	plot.nap = nap
	plot.waited = nil
	plot.hadNap = plot.hadNap or nap ~= nil
	if before and nap == nil and isSameOwner and BedRules.isRested(before, now()) then
		greet(plot)
	elseif not isRising(plot) or not isSameOwner then
		empty(plot)
	end
end

-- Whether what lies in the bed of `plot` is not what has to lie there now.
local function isStale(plot: Plot, state: BedRules.State): boolean
	local sleeper = plot.sleeper
	if sleeper == nil then
		return true
	end
	local isUp = sleeper.letters == nil
	return isUp ~= (state == "Awake")
		or (sleeper.isBlocks and ctx.BeastView.isCreature(sleeper.nap.species))
end

-- Whether the player sees the bed of `plot` now: from the gate, the treadmill may stand before it.
local function isSeen(plot: Plot): boolean
	local toScreen = ctx.deps.toScreen
	local head = plot.place.Position + Vector3.yAxis * Bed.Top
	return isUncovered
		and distance(plot) <= Bed.SeenStuds
		and (toScreen == nil or toScreen(head) ~= nil)
end

-- Has the beast that woke up while the player was away wait in their bed, which is `plot`, until they look, and
-- grow then: `seconds` more went by.
local function welcome(plot: Plot, seconds: number)
	local waited = plot.waited
	if waited then
		plot.waited = waited + seconds
		if plot.sleeper and (isSeen(plot) or waited >= WAIT_SECONDS) then
			plot.nap, plot.waited = nil, nil
			greet(plot)
		end
		return
	end
	local woke = ctx.EconomyControls.woke()
	if plot.hadNap or woke == nil or not isOwn(plot) then
		return
	end
	plot.hadNap = true
	if not CameraShot.isStill() then
		plot.nap, plot.waited = BedRules.napOf(woke), 0
	end
end

-- Draws who sleeps in the bed of `plot` while it is near, as it is now, and the open blanket otherwise. Returns
-- whether it drew somebody, which it does not when it `waits`.
local function check(plot: Plot, waits: boolean): boolean
	local drew = false
	local nap = plot.nap
	local state = BedRules.stateOf(nap, now())
	if nap and not isRising(plot) then
		local reach = WorldConfig.PenViewDistance
			+ if plot.sleeper then WorldConfig.PenViewMargin else 0
		if distance(plot) > reach then
			empty(plot)
		elseif isStale(plot, state) and not waits then
			drew = true
			empty(plot)
			plot.blanket.Parent = nil
			plot.sleeper =
				Sleeper.new(nap, state == "Awake", plot.index, plot.color, ctx.BeastView, plot.home)
		end
	end
	-- The moon lights the bed that has somebody to show, and that of the player, which asks for somebody.
	plot.tap.MaxActivationDistance = if isOwn(plot) then Bed.TapStuds else 0
	plot.lamp.Enabled = not isLow and (plot.sleeper ~= nil or isOwn(plot))
	local sleeper = plot.sleeper
	Sign.show(plot.sign, {
		nap = plot.nap,
		state = state,
		left = if plot.nap then plot.nap.wakesAt - now() else 0,
		isOwn = isOwn(plot),
		isClosed = ctx.EconomyControls.bedState() == "closed",
		grew = if sleeper and sleeper.morning then sleeper.nap.grown or NORMAL else nil,
		distance = distance(plot),
		isHidden = ctx.ProgressControls.training() ~= nil,
	})
	return drew
end

-- Moves the letters and the morning of `plot` on.
local function advance(plot: Plot, seconds: number)
	local sleeper = plot.sleeper
	if sleeper == nil then
		return
	end
	if sleeper.morning then
		local spot = BedRules.spot(plot.index)
		Sleeper.rise(sleeper, Vector3.new(spot.x, 0, spot.z), seconds)
		-- It stands where it landed until PenView draws it there, or for a moment when nobody does.
		if sleeper.morning > Bed.Morning.Seconds + LANDED_SECONDS then
			empty(plot)
		end
	elseif sleeper.letters and not isLow and distance(plot) <= Bed.NearStuds then
		Letters.step(sleeper.letters, seconds)
	end
end

-- The one loop of the module.
local function step(seconds: number)
	debug.profilebegin(SCOPE)
	for _, plot in plots do
		advance(plot, seconds)
	end
	sinceCheck += seconds
	if sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		-- One at a time: a look has no time for eight.
		local drew = false
		for _, plot in plots do
			welcome(plot, BeastLook.ViewCheckSeconds)
			drew = check(plot, drew) or drew
		end
	end
	debug.profileend()
end

-- Puts the bed of plot `index` in the world.
local function build(model: Model, index: number, root: Folder): Plot
	local place, color = BedRules.place(index), PlotLookRules.colorOf(index)
	local trove = connections:Extend()
	local home: Folder = trove:Add(Instance.new("Folder"))
	home.Name = `Plot{index}`
	local frame = Bedding.build("Bed", Bed.Frame, color, place)
	local blanket = Bedding.build("Blanket", Bed.Blanket, color, place)
	blanket.Parent = frame
	frame.Parent = home
	local sign = Sign.new(place, home, trove)
	home.Parent = root
	-- Last: from where nobody sees the pen, this takes the bed out of the world.
	ctx.MapPieceView.keep(frame, home, PEN)
	return {
		model = model,
		index = index,
		place = place,
		color = color,
		trove = trove,
		home = home,
		frame = frame,
		blanket = blanket,
		lamp = Bedding.lamp(frame, place),
		tap = Bedding.tap(home, place, function()
			ctx.PanelControls.open("Pen")
		end),
		sign = sign,
		owner = nil,
		nap = nil,
		sleeper = nil,
		hadNap = false,
		waited = nil,
	}
end

local function track(instance: Instance)
	local index, root = instance:GetAttribute("PlotIndex"), folder
	if
		not instance:IsA("Model")
		or plots[instance]
		or not WorldLayout.isPlot(index)
		or root == nil
	then
		return
	end
	local plot = build(instance, index :: number, root)
	plots[instance] = plot
	for _, name in Naps.Attributes do
		plot.trove:Connect(instance:GetAttributeChangedSignal(name), function()
			read(plot)
		end)
	end
	read(plot)
end

local function untrack(instance: Instance)
	local plot = if instance:IsA("Model") then plots[instance] else nil
	if plot then
		plots[plot.model] = nil
		empty(plot)
		plot.blanket:Destroy()
		connections:Remove(plot.trove)
	end
end

-- Stores dependencies and creates state. Must not yield.
function BedView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the beds, follows the tagged plots and starts the loop.
function BedView.start()
	local worldRoot, frame = ctx.deps.worldRoot, ctx.deps.frame
	if worldRoot == nil or frame == nil then
		return
	end
	local views: Folder = connections:Add(Instance.new("Folder"))
	views.Name = FOLDER_NAME
	views.Parent = worldRoot
	folder = views
	local settings = ctx.SettingsControls
	local function readDetail()
		isLow = settings.detail() == "Low"
	end
	connections:Connect(settings.Changed, readDetail)
	readDetail()
	local forget = FirstCover.whenGone(function()
		isUncovered = true
	end)
	connections:Add(function()
		forget()
	end)
	connections:Connect(CollectionService:GetInstanceAddedSignal(TAG), track)
	connections:Connect(CollectionService:GetInstanceRemovedSignal(TAG), untrack)
	for _, instance in CollectionService:GetTagged(TAG) do
		track(instance)
	end
	connections:Connect(frame, step)
end

local function plotOf(index: number): Plot?
	for _, plot in plots do
		if plot.index == index then
			return plot
		end
	end
	return nil
end

-- The beast of the bed of plot `index` that gets up, or that waits to be seen, as it will be in the pen, where it
-- is not yet.
function BedView.rising(index: number): WorldViews.Riser?
	local plot = plotOf(index)
	local sleeper = if plot then plot.sleeper else nil
	if plot == nil or sleeper == nil or hasLanded(plot) then
		return nil
	end
	local nap = sleeper.nap
	local isOn = isRising(plot) or plot.waited ~= nil
	return if isOn
		then { species = nap.species, mutation = nap.mutation, size = nap.grown }
		else nil
end

-- The species of the beast that has just leapt from the bed of plot `index` into its pen, told once: who asks
-- draws it from there on.
function BedView.takeLeap(index: number): string?
	local plot = plotOf(index)
	local sleeper = if plot and hasLanded(plot) then plot.sleeper else nil
	if plot == nil or sleeper == nil then
		return nil
	end
	empty(plot)
	return sleeper.nap.species
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BedViewController = BedView

return controller
