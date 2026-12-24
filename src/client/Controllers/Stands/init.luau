--!strict
-- Stands: the stands of the player's own plot (decisions D05 and D12 of spec 005): the upgrades, the
-- rebirth, the pen and the biomes, each a sign that says what comes next and a circle on the ground. The
-- window opens for who stops in the circle and closes when they leave it; never for who carries a beast,
-- pulls the cart or trains (Rules/StandRules). Only this client has them, for its plot alone; the menu and
-- the keys open the same windows from anywhere.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Stands)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local OwnPlot = require(script.Parent.Parent.UI.OwnPlot)
local Theme = require(script.Parent.Parent.UI.Theme)
local Board = require(script.Board)
local Ring = require(script.Ring)
local Signs = require(script.Signs)

type ClientContext = ClientContext.ClientContext
type PanelName = ClientContext.PanelName

local NAME = "Stands"
-- The goal of the tutorial that asks for an upgrade, whose circle calls then.
local TUTORIAL_GOAL = "upgrade"
local LOOKS: { [string]: Board.Props } = {
	Upgrades = { title = Copy.Hud.Panels.Upgrades, icon = "Upgrades", theme = "green" },
	Rebirth = { title = Copy.Hud.Panels.Rebirth, icon = "Rebirth", theme = "orange" },
	Pen = { title = Copy.Hud.Panels.Pen, icon = "Paw", theme = "blue" },
	Biomes = { title = Copy.Panels.Biomes, icon = "Meadow", theme = "yellow" },
}
for _, look in LOOKS do
	table.freeze(look)
end
table.freeze(LOOKS)

-- A stand in the world.
type Stand = { read panel: PanelName, read board: Board.Handle, read ring: Ring.Handle }

local Stands = {}

Stands.name = NAME

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made; what stands on the plot, into one of
-- its own, which goes when the player changes plot.
local connections = Trove.new()
local built: Packages.Trove = connections:Extend()
local stands: { Stand } = {}
-- The plot they stand on, and how the player is with their circles.
local plot: number? = nil
local state = StandRules.away
local phase = 0

local function buildStand(stand: Config.Stand, index: number, folder: Folder): Stand
	local look = LOOKS[stand.Panel]
	local model = Instance.new("Model")
	model.Name = `{stand.Panel}Stand`
	local circle = StandRules.place(index, stand.At)
	local sign = StandRules.place(index, stand.Sign)
	local turn = CFrame.Angles(0, math.rad(stand.Turn), 0)
	local made: Stand = {
		panel = stand.Panel,
		board = Board.new(model, CFrame.new(sign.x, 0, sign.z) * turn, look, built),
		-- The icon of the circle is read from the mouth of the plot too.
		ring = Ring.new(model, CFrame.new(circle.x, 0, circle.z), Config.Size, look, built),
	}
	model.Parent = folder
	return made
end

local function writeSigns()
	for _, stand in stands do
		stand.board.write(Signs.read(ctx, stand.panel))
	end
end

-- Has the circle of the upgrades call while the tutorial sends the player there.
local function callOut()
	local step = ctx.TutorialView.view()
	for _, stand in stands do
		stand.ring.call(stand.panel == "Upgrades" and step ~= nil and step.goal == TUTORIAL_GOAL)
	end
end

-- Puts the stands on the player's plot, or takes them away without one.
local function onPlot()
	local layout: WorldLayout.Plot? = OwnPlot.layout(ctx)
	local value = ctx.ClientState.get("plot")
	local index = if layout and type(value) == "number" then value else nil
	if index == plot then
		return
	end
	plot = index
	table.clear(stands)
	built:Clean()
	local root = ctx.deps.worldRoot
	if index == nil or root == nil then
		return
	end
	local folder: Folder = built:Add(Instance.new("Folder"))
	folder.Name = NAME
	for _, stand in Config.Stands do
		table.insert(stands, buildStand(stand, index, folder))
	end
	writeSigns()
	callOut()
	folder.Parent = root
end

-- Whether the player is at something a window would interrupt.
local function isBusy(): boolean
	local cart = ctx.CartControls.view()
	return #ctx.TripControls.cargo() > 0
		or ctx.EconomyControls.fullPen() ~= nil
		or ctx.ProgressControls.training() ~= nil
		or (cart ~= nil and cart.mode == "out")
end

-- How full the circle of `panel` is at `now`: as long as the player has stood in it.
local function fullness(panel: PanelName, now: number): number
	if panel ~= state.panel then
		return 0
	elseif state.isSpent then
		return if state.isOpen then 1 else 0
	end
	return math.clamp((now - state.since) / Config.OpenSeconds, 0, 1)
end

local function step(seconds: number)
	local clock = ctx.deps.clock
	if clock == nil or (plot == nil and state.panel == nil) then
		return
	end
	debug.profilebegin(NAME)
	local now = clock()
	local panels = ctx.PanelControls
	local before = state.panel
	local busy = isBusy()
	local act: StandRules.Act?
	state, act = StandRules.step(state, {
		plot = plot,
		at = OwnPlot.standing(ctx),
		now = now,
		isBusy = busy,
		current = panels.current(),
	})
	if act == "close" then
		panels.close()
	elseif act == "open" and before then
		panels.open(before)
	end
	local cameraPosition = ctx.deps.cameraPosition
	local camera = if cameraPosition then cameraPosition() else nil
	phase = (phase + Theme.Stands.Icon.BobSpeed * seconds) % (2 * math.pi)
	for index, stand in stands do
		stand.board.bob(phase + index, camera)
		stand.board.call(not busy)
		stand.ring.fill(fullness(stand.panel, now), seconds)
	end
	debug.profileend()
end

-- Stores dependencies and creates state. Must not yield.
function Stands.init(context: ClientContext)
	ctx = context
end

-- Puts the stands on the plot the player has, or as soon as they have one, and follows what they say.
function Stands.start()
	connections:Connect(ctx.ClientState.changed("plot"), onPlot)
	local economy, progress = ctx.EconomyControls, ctx.ProgressControls
	connections:Connect(economy.CoinsChanged, writeSigns)
	connections:Connect(economy.PenChanged, writeSigns)
	connections:Connect(economy.UpgradesChanged, writeSigns)
	connections:Connect(progress.SpeedChanged, writeSigns)
	connections:Connect(progress.RebirthsChanged, writeSigns)
	connections:Connect(progress.TrainingChanged, writeSigns)
	-- It may arrive after the rebirth that gives the cart and has no signal in ProgressControls, which
	-- reads it after this handler: the signs are written once it did.
	connections:Connect(ctx.ClientState.changed("carts"), function()
		task.defer(writeSigns)
	end)
	connections:Connect(ctx.BiomeControls.Changed, writeSigns)
	connections:Connect(ctx.TutorialView.Changed, callOut)
	if ctx.deps.frame then
		connections:Connect(ctx.deps.frame, step)
	end
	onPlot()
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ClientModule = Stands

return controller
