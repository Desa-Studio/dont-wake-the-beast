--!strict
-- PlotView: draws the pen of each plot the server tags `Plot` with the look of its owner's rebirths
-- (Config/PlotLooks; spec 007, P1), so that everybody sees from the plaza who has come how far. When an
-- owner is reborn their pen is built again (PlotView/Growth): that of the player waits for the scene of
-- their rebirth to call `grow`. On the player's own pen floats a piece of the look to come (Token).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local PlotLookRules = require(ReplicatedStorage.Shared.Rules.PlotLookRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local PlotLook = require(ReplicatedStorage.Shared.Types.PlotLook)
local Assembly = require(script.Assembly)
local Growth = require(script.Growth)
local Token = require(script.Token)

type ClientContext = ClientContext.ClientContext

-- What stands on a plot: the look `number` of Config/PlotLooks, in a folder of its own.
type Drawing = { read number: number, read home: Folder, read assembly: Assembly.Assembly }

-- One tagged plot.
type Plot = {
	read model: Model,
	read index: number,
	read origin: CFrame,
	read color: Color3,
	read trove: Packages.Trove,
	-- Who owns it and how many times they were reborn, as last read.
	owner: number?,
	rebirths: number?,
	drawing: Drawing?,
	-- What gives way to the drawing, and how far that is, while the pen is built again.
	before: Drawing?,
	growth: Growth.Growth?,
	-- Whether the drawing is not that of `rebirths` any more, or has a mesh to wait for.
	isStale: boolean,
	-- How long, in seconds, its rebirth still waits for `grow`.
	hold: number?,
	token: Token.Token?,
	-- The look the token stands for.
	promised: number?,
}

local SCOPE = "PlotView"
local TAG = "Plot"
local FOLDER_NAME = "PlotViews"
local OWNER, REBIRTHS = "OwnerUserId", "Rebirths"
-- The pen of the first look: every other is seen from as far. And its board and its roof, over all of them.
local PEN, PEN_TINT = "Pen", "PenTint"

local PlotView = {}

PlotView.name = "PlotView"

local ctx: ClientContext
-- Every connection and instance of the module goes into a trove when it is made.
local connections = Trove.new()
local plots: { [Model]: Plot } = {}
local folder: Folder? = nil
local sinceCheck = 0
-- Whether the player asked for few effects (decision D98 of spec 001).
local isLow = false
-- How long the next rebirth of the player does not wait: `grow` came before the news of it.
local asked = 0

local function numberAttribute(model: Model, name: string): number?
	local value = model:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

local function isOwn(plot: Plot): boolean
	return plot.owner == ctx.deps.userId
end

local function maker(): Assembly.Maker
	return {
		make = function(name: string): Model?
			return ctx.MapPieceView.make(name)
		end,
		isComing = ctx.MapPieceView.isComing,
		tint = ctx.deps.pieceTint,
	}
end

-- The colour of the plot whose middle is at `x`: that of its board and its roof.
local function colorAt(x: number): Color3
	for _, landmark in Landmarks do
		if landmark.Piece == PEN_TINT and landmark.At.X == x and landmark.Tint then
			return landmark.Tint
		end
	end
	return Color3.new(1, 1, 1)
end

local function dropToken(plot: Plot)
	if plot.token then
		plot.token.destroy()
		plot.token, plot.promised = nil, nil
	end
end

-- Takes down what gives way on `plot`, and leaves whole what comes.
local function endGrowth(plot: Plot)
	if plot.growth then
		Growth.finish(plot.growth)
		plot.growth = nil
	end
	if plot.before then
		plot.before.home:Destroy()
		plot.before = nil
	end
end

local function drop(plot: Plot)
	endGrowth(plot)
	dropToken(plot)
	if plot.drawing then
		plot.drawing.home:Destroy()
		plot.drawing = nil
	end
end

-- Puts look `number` on `plot`.
local function build(plot: Plot, number: number, root: Folder): Drawing
	local home = Instance.new("Folder")
	home.Name = `Plot{plot.index}`
	local set = PlotLooks.Looks[number].Pen
	local assembly = Assembly.build(
		`Look{number}`,
		set,
		plot.origin,
		{ owned = plot.color, unlit = nil },
		maker()
	)
	assembly.model.Parent = home
	home.Parent = root
	return { number = number, home = home, assembly = assembly }
end

-- Draws `plot` as its owner has it now, at once or, with `grows`, built again before everybody's eyes.
local function draw(plot: Plot, root: Folder, grows: boolean)
	endGrowth(plot)
	local before = plot.drawing
	local after = build(plot, PlotLookRules.at(plot.rebirths), root)
	plot.drawing = after
	plot.hold = nil
	plot.isStale = after.assembly.isLate
	if grows and not isLow and not CameraShot.isStill() then
		plot.before = before
		plot.growth =
			Growth.start(if before then before.assembly else nil, after.assembly, after.home)
	elseif before then
		before.home:Destroy()
	end
	-- Last: from where nobody sees the pen, this takes the model out of the world.
	ctx.MapPieceView.keep(after.assembly.model, after.home, PEN)
end

-- Reads who owns `plot` and how many times they were reborn, and what that changes.
local function read(plot: Plot)
	local owner = numberAttribute(plot.model, OWNER)
	local rebirths = numberAttribute(plot.model, REBIRTHS)
	if owner == plot.owner and rebirths == plot.rebirths then
		return
	end
	local isReborn = owner ~= nil
		and owner == plot.owner
		and PlotLookRules.isRebirth(plot.rebirths, rebirths)
	plot.owner, plot.rebirths = owner, rebirths
	if isReborn and plot.drawing then
		-- That of the player waits for the scene, unless the scene asked already.
		plot.hold = if isOwn(plot) and asked <= 0 then PlotLooks.HoldSeconds else 0
		return
	end
	plot.hold = nil
	plot.isStale = true
end

-- Whether any of `pieces` is still being made.
local function isWaiting(pieces: { PlotLook.Piece }): boolean
	for _, piece in pieces do
		if ctx.MapPieceView.isComing(piece.Piece) then
			return true
		end
	end
	return false
end

-- Whether the token of `plot` was made without a mesh that is here now.
local function isTokenLate(plot: Plot): boolean
	local token, promised = plot.token, plot.promised
	return token ~= nil
		and promised ~= nil
		and token.assembly.isLate
		and not isWaiting(PlotLooks.Looks[promised].Token.Pieces)
end

-- Shows on the player's pen what comes next, and nothing on the others.
local function promise(plot: Plot, root: Folder)
	local rebirth = if isOwn(plot)
			and plot.hold == nil
			and plot.growth == nil
		then PlotLookRules.nextAt(plot.rebirths)
		else nil
	local wanted = if rebirth then PlotLookRules.at(rebirth) else nil
	if wanted ~= plot.promised or isTokenLate(plot) then
		dropToken(plot)
		if wanted then
			plot.token = Token.new(PlotLooks.Looks[wanted], plot.origin, maker(), root)
			plot.promised = wanted
		end
	end
	if plot.token then
		-- The camera of the training looks at the runner, not at the pen.
		plot.token.label.Enabled = ctx.ProgressControls.training() == nil
	end
end

-- Whether the drawing of `plot` can be made again now: with a mesh on its way, only once it is here.
local function isDue(plot: Plot): boolean
	if not plot.isStale or plot.growth or plot.hold then
		return false
	end
	local drawing = plot.drawing
	if drawing == nil or drawing.number ~= PlotLookRules.at(plot.rebirths) then
		return true
	end
	return not isWaiting(PlotLooks.Looks[drawing.number].Pen.Pieces)
end

-- Draws at most one of the plots that changed: a frame has no time for eight.
local function catchUp(root: Folder)
	for _, plot in plots do
		if isDue(plot) then
			draw(plot, root, false)
			return
		end
	end
end

-- Moves on what is built again and the piece that turns on the player's pen.
local function advance(plot: Plot, root: Folder, seconds: number)
	if plot.growth and Growth.step(plot.growth, seconds) then
		endGrowth(plot)
	end
	local hold = plot.hold
	if hold then
		plot.hold = hold - seconds
		if hold - seconds <= 0 then
			draw(plot, root, true)
		end
	end
	if plot.token then
		Token.step(plot.token, seconds)
	end
end

-- The one loop of the module.
local function step(seconds: number)
	local root = folder
	if root == nil or not ctx.MapPieceView.isReady() then
		return
	end
	debug.profilebegin(SCOPE)
	asked = math.max(0, asked - seconds)
	catchUp(root)
	for _, plot in plots do
		advance(plot, root, seconds)
	end
	sinceCheck += seconds
	if sinceCheck >= BeastLook.ViewCheckSeconds then
		sinceCheck = 0
		for _, plot in plots do
			promise(plot, root)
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

local function track(instance: Instance)
	local index = instance:GetAttribute("PlotIndex")
	if not instance:IsA("Model") or plots[instance] or not isPlotIndex(index) then
		return
	end
	local number = index :: number
	local x = WorldLayout.plot(number).origin.x
	local plot: Plot = {
		model = instance,
		index = number,
		origin = CFrame.new(x, 0, 0),
		color = colorAt(x),
		trove = connections:Extend(),
		owner = nil,
		rebirths = nil,
		drawing = nil,
		before = nil,
		growth = nil,
		isStale = true,
		hold = nil,
		token = nil,
		promised = nil,
	}
	plots[instance] = plot
	local function onChange()
		read(plot)
	end
	plot.trove:Connect(instance:GetAttributeChangedSignal(OWNER), onChange)
	plot.trove:Connect(instance:GetAttributeChangedSignal(REBIRTHS), onChange)
	read(plot)
end

local function untrack(instance: Instance)
	local plot = if instance:IsA("Model") then plots[instance] else nil
	if plot then
		plots[plot.model] = nil
		drop(plot)
		connections:Remove(plot.trove)
	end
end

-- Stores dependencies and creates state. Must not yield.
function PlotView.init(context: ClientContext)
	ctx = context
end

-- Makes the folder of the looks, follows the tagged plots and starts the loop.
function PlotView.start()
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

-- Builds the player's own pen again after their rebirth: the scene of the rebirth calls it when the pen is
-- in view. Without a rebirth that waits, the next one, if it comes at once, does not wait.
function PlotView.grow()
	for _, plot in plots do
		if isOwn(plot) and plot.hold then
			plot.hold = 0
			return
		end
	end
	asked = PlotLooks.HoldSeconds
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.PlotViewController = PlotView

return controller
