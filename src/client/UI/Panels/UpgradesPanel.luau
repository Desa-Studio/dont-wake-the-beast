--!strict
-- UpgradesPanel: the panel of the upgrades bought with coins: one row per upgrade (UpgradeRow), and
-- gray ones until the server sends their levels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local UpgradeRow = require(script.Parent.UpgradeRow)

type ClientContext = ClientContext.ClientContext
type Rows = { [Economy.UpgradeName]: (status: UpgradeRow.Status) -> () }

local NAME = "UpgradesPanel"
local PANELS = Theme.Panels

local UpgradesPanel = {}

-- A row per upgrade in `list`, owned by `trove`: the functions that write them, by name.
local function buildRows(list: Instance, ctx: ClientContext, trove: Packages.Trove): Rows
	local rows: Rows = {}
	for order, name in Economy.UpgradeNames do
		rows[name] = UpgradeRow.new(list, {
			name = name,
			order = order,
			clock = ctx.deps.clock or os.clock,
			onBuy = function()
				ctx.EconomyControls.buy(name)
			end,
		}, trove)
	end
	return rows
end

-- Writes `rows` as `ctx` has the player.
local function refresh(rows: Rows, ctx: ClientContext)
	local economy = ctx.EconomyControls
	-- Reason: UpgradeLevels has a field per upgrade name; read here by the name of each row.
	local levels = (economy.upgrades() :: any) :: { [string]: number }
	for name, update in rows do
		update({
			level = levels[name],
			coins = economy.coins(),
			hasCart = ctx.CartControls.view() ~= nil,
			isWaiting = economy.isWaiting(`buy:{name}`),
		})
	end
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function UpgradesPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props = {
		title = Copy.Panels.Upgrades.Title,
		header = "blue",
		icon = "Upgrades",
		panel = "Upgrades",
	}
	local body = PanelWindow.new(root, ctx, windowProps, trove).body
	local content = Layers.frame("Content", body)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, PANELS.Gap)
	local rows = buildRows(PanelWindow.scroller(content, "Rows", layout), ctx, trove)
	local economy = ctx.EconomyControls
	local setLoaded = PanelStates.waiting(body, content, PANELS.Waiting.Upgrades, trove)
	local function update()
		setLoaded(economy.isLoaded("upgrades"))
		refresh(rows, ctx)
	end
	trove:Connect(economy.UpgradesChanged, update)
	trove:Connect(economy.CoinsChanged, update)
	trove:Connect(economy.WaitingChanged, update)
	trove:Connect(ctx.CartControls.Changed, update)
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return UpgradesPanel
