--!strict
-- BedView: draws the bed of dreams of each plot the server tags `Plot`, and in it the beast its owner sent to
-- sleep, which the server writes on the model as it writes the coins: `NapSpecies`, `NapMutation`,
-- `NapSize`, `NapGrown` and `NapUntil` (spec 010, P). Over the bed a sign says how long is left. When a beast
-- that slept to the end leaves the bed, everybody near sees its morning, and only then does PenView draw it
-- in the pen.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local PlotLookRules = require(ReplicatedStorage.Shared.Rules.PlotLookRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pill = require(script.Parent.Parent.UI.World.Pill)
local Bedding = require(script.Bedding)
local Letters = require(script.Letters)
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
	read sign: Pill.Pill,
	owner: number?,
	nap: BedRules.Nap?,
	sleeper: Sleeper.Sleeper?,
	-- Whether a beast has just leapt from the bed into the pen, and nobody asked about it yet.
	hasLeapt: boolean,
	-- What the sign says now.
	said: string?,
}

local SCOPE = "BedView"
local TAG = "Plot"
local FOLDER_NAME = "BedViews"
-- What shows as far as a bed does: the pen it belongs to.
local PEN = "Pen"
local NAP_ATTRIBUTES =
	{ "NapSpecies", "NapMutation", "NapSize", "NapGrown", "NapUntil", "OwnerUserId" }
table.freeze(NAP_ATTRIBUTES)
local SIGN_SIZE = Vector2.new(350, 42)
local SIGN_SCALE = 0.6
local ASLEEP = ColorSequence.new(Color3.fromRGB(160, 132, 255), Color3.fromRGB(86, 62, 196))
local UP = ColorSequence.new(Color3.fromRGB(255, 220, 96), Color3.fromRGB(244, 150, 30))

local BedView = {}

BedView.name = SCOPE

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
local sinceCheck = 0
-- Whether the player asked for few effects (decision D98 of spec 001).
local isLow = false

local function text(model: Model, name: string): string?
	local value = model:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

local function number(model: Model, name: string): number?
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- The nap the server shows on `model`, or nil without one.
local function napOf(model: Model): BedRules.Nap?
	local species, wakesAt = text(model, "NapSpecies"), number(model, "NapUntil")
	if species == nil or wakesAt == nil then
		return nil
	end
	return {
		species = species,
		mutation = text(model, "NapMutation"),
		size = text(model, "NapSize"),
		grown = text(model, "NapGrown"),
		wakesAt = wakesAt,
	}
end

local function isSame(one: BedRules.Nap?, other: BedRules.Nap?): boolean
	if one == nil or other == nil then
		return one == other
	end
	return one.species == other.species
		and one.mutation == other.mutation
		and one.size == other.size
		and one.grown == other.grown
		and one.wakesAt == other.wakesAt
end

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
	local sleeper = plot.sleeper
	return sleeper ~= nil and sleeper.morning ~= nil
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
	if sleeper == nil or isLow or CameraShot.isStill() then
		empty(plot)
		return
	end
	Sleeper.wake(sleeper, ctx.BeastView)
	ctx.Effects.cheer(plot.place * CFrame.new(0, Bed.Top + Bed.Most.Y, 0), plot.color)
end

-- Reads who owns `plot` and who sleeps in it, and what that changes.
local function read(plot: Plot)
	local owner, nap = number(plot.model, "OwnerUserId"), napOf(plot.model)
	local before = plot.nap
	local isSameOwner = owner == plot.owner
	plot.owner = owner
	if isSame(nap, before) and isSameOwner then
		return
	end
	plot.nap = nap
	if before and nap == nil and isSameOwner and BedRules.isRested(before, now()) then
		greet(plot)
	elseif not isRising(plot) or not isSameOwner then
		empty(plot)
	end
end

-- What the sign of `plot` says, and nil when it says nothing.
local function wordsOf(plot: Plot, state: BedRules.State): string?
	local sleeper, nap, copy = plot.sleeper, plot.nap, Copy.Bed
	if sleeper and isRising(plot) then
		return if sleeper.nap.grown == "Large" then copy.GrewBig else copy.Grew
	elseif nap == nil then
		return if isOwn(plot) then copy.Empty else nil
	elseif state == "Awake" then
		return copy.Awake
	end
	local form = if nap.grown == "Large" then copy.Big else copy.Bigger
	return string.format(form, Format.wait(nap.wakesAt - now()))
end

local function sign(plot: Plot, state: BedRules.State)
	local words = wordsOf(plot, state)
	local gui = plot.sign.gui
	gui.Enabled = words ~= nil and ctx.ProgressControls.training() == nil
	gui.MaxDistance = if isOwn(plot) then Bed.OwnSignStuds else Bed.SignStuds
	if words and words ~= plot.said then
		plot.said = words
		plot.sign.write(words)
		plot.sign.paint(if isRising(plot) or state == "Awake" then UP else ASLEEP)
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

-- Draws who sleeps in the bed of `plot` while it is near, as it is now, and the open blanket otherwise.
local function check(plot: Plot)
	local nap = plot.nap
	local state = BedRules.stateOf(nap, now())
	if nap and not isRising(plot) then
		local reach = WorldConfig.PenViewDistance
			+ if plot.sleeper then WorldConfig.PenViewMargin else 0
		if not isOwn(plot) and distance(plot) > reach then
			empty(plot)
		elseif isStale(plot, state) then
			empty(plot)
			plot.blanket.Parent = nil
			plot.sleeper =
				Sleeper.new(nap, state == "Awake", plot.index, plot.color, ctx.BeastView, plot.home)
		end
	end
	-- The moon lights the bed that has somebody to show, and that of the player, which asks for somebody.
	plot.lamp.Enabled = not isLow and (plot.sleeper ~= nil or isOwn(plot))
	sign(plot, state)
end

-- Moves the letters and the morning of `plot` on.
local function advance(plot: Plot, seconds: number)
	local sleeper = plot.sleeper
	if sleeper == nil then
		return
	end
	if sleeper.morning then
		local spot = BedRules.spot(plot.index)
		if Sleeper.rise(sleeper, Vector3.new(spot.x, 0, spot.z), seconds) then
			empty(plot)
			plot.hasLeapt = true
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
		for _, plot in plots do
			check(plot)
		end
	end
	debug.profileend()
end

local function isPlotIndex(index: unknown): boolean
	return type(index) == "number"
		and index % 1 == 0
		and index >= 1
		and index <= WorldConfig.PlotCount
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
	local anchor = Pill.anchor("BedSign", place * CFrame.new(0, Bed.SignUp, 0))
	anchor.Parent = home
	local label = Pill.new({
		name = "BedSign",
		icon = "Sleep",
		size = SIGN_SIZE,
		scale = SIGN_SCALE,
		reach = Bed.SignStuds,
		colors = ASLEEP,
	}, anchor)
	label.gui.Enabled = false
	trove:Add(function()
		label.destroy()
	end)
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
		sign = label,
		owner = nil,
		nap = nil,
		sleeper = nil,
		hasLeapt = false,
		said = nil,
	}
end

local function track(instance: Instance)
	local index, root = instance:GetAttribute("PlotIndex"), folder
	if not instance:IsA("Model") or plots[instance] or not isPlotIndex(index) or root == nil then
		return
	end
	local plot = build(instance, index :: number, root)
	plots[instance] = plot
	for _, name in NAP_ATTRIBUTES do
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

-- Whether the beast that slept in the bed of plot `index` is getting up: it is not in the pen yet.
function BedView.isRising(index: number): boolean
	local plot = plotOf(index)
	return plot ~= nil and isRising(plot)
end

-- Whether a beast has just leapt from the bed of plot `index` into its pen, told once.
function BedView.takeLeap(index: number): boolean
	local plot = plotOf(index)
	local hasLeapt = plot ~= nil and plot.hasLeapt
	if plot then
		plot.hasLeapt = false
	end
	return hasLeapt
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.BedViewController = BedView

return controller
