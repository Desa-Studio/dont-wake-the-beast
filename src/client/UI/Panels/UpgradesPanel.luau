--!strict
-- UpgradesPanel: the panel of the upgrades bought with coins: one row per upgrade with its icon,
-- name, level, the effect of its next level and the button that buys it. A badge over the icon
-- marks an upgrade at its top level, or one locked until the player has a cart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

type ClientContext = ClientContext.ClientContext
type UpgradeName = Economy.UpgradeName

local NAME = "UpgradesPanel"
local TITLE = "Upgrades"
local MAX_TEXT = "MAX"
local CART_TEXT = "Needs a cart"
local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local ROW = PANELS.Row
-- Reason: Config/Upgrades is a record of the six upgrades; read here by their names.
local CONFIGS = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }
-- The icon of each upgrade: the Calm Kit shares the Calm's, the cart upgrades the cart's.
local ICONS: { [UpgradeName]: string } = {
	Pen = "Paw",
	Feeder = "Feeder",
	CalmKit = "Calm",
	SoftGrip = "SoftGrip",
	Cage = "Cart",
	Suspension = "Cart",
}
table.freeze(ICONS)

-- One row: what changes in it when the level or the balance does.
type Row = {
	name: UpgradeName,
	level: Label.Handle,
	effect: Label.Handle,
	buy: Button.Handle,
	maxed: Frame,
	locked: Frame,
}

local UpgradesPanel = {}

-- The icon of the upgrade with its two badges, Check and Lock, hidden until they apply.
local function buildIcon(row: Frame, name: UpgradeName, trove: Packages.Trove): (Frame, Frame)
	local icon = Icon.new(row, { name = ICONS[name], size = ROW.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, PANELS.Gap, 0.5, 0)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	local badges: { Frame } = {}
	for _, badgeName in { "Check", "Lock" } do
		local badge = Icon.new(icon.instance, { name = badgeName, size = ROW.Badge })
		Layers.own(trove, badge)
		badge.instance.Name = `{badgeName}Badge`
		badge.instance.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.instance.Position = UDim2.fromScale(1, 1)
		badge.instance.Rotation = -SIZES.WindowIcon.Tilt
		badge.instance.ZIndex = Layers.Z.Sticker
		badge.instance.Visible = false
		table.insert(badges, badge.instance)
	end
	return badges[1], badges[2]
end

-- A label of `size` in `row` that writes `text`, owned by `trove`.
local function label(
	row: Frame,
	trove: Packages.Trove,
	size: Label.Size,
	text: string
): Label.Handle
	local handle = Label.new(row, { text = text, size = size, align = "left" })
	Layers.own(trove, handle)
	return handle
end

-- The name over the level, after the icon, and the effect in the middle; returns the level and
-- the effect.
local function buildInfo(
	row: Frame,
	name: UpgradeName,
	trove: Packages.Trove
): (Label.Handle, Label.Handle)
	local left = 2 * PANELS.Gap + ROW.Icon
	local body, small = SIZES.Text.body.Height, SIZES.Text.small.Height
	local title = label(row, trove, "body", CONFIGS[name].DisplayName)
	title.instance.Position = UDim2.fromOffset(left, PANELS.Gap)
	title.instance.Size = UDim2.new(ROW.Info, -left, 0, body)
	local level = label(row, trove, "small", "")
	level.instance.Position = UDim2.fromOffset(left, PANELS.Gap + body)
	level.instance.Size = UDim2.new(ROW.Info, -left, 0, small)
	local effect = label(row, trove, "small", CONFIGS[name].EffectText)
	-- As tall as the name and the level together: a long effect takes two or three lines, not tiny letters.
	effect.instance.AnchorPoint = Vector2.new(0, 0.5)
	effect.instance.Position = UDim2.new(ROW.Info, PANELS.Gap, 0.5, 0)
	effect.instance.Size =
		UDim2.new(1 - ROW.Info, -(ROW.Button.X + 3 * PANELS.Gap), 0, body + small)
	return level, effect
end

-- The row of upgrade `name` in `list`, at `order`, owned by `trove`; its button calls `onBuy`.
local function buildRow(
	list: Instance,
	name: UpgradeName,
	order: number,
	trove: Packages.Trove,
	onBuy: () -> ()
): Row
	local frame = Layers.frame(`{name}Row`, nil)
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, ROW.Height)
	frame.BackgroundTransparency = SIZES.Slot.Fade
	frame.BackgroundColor3 = COLORS.Slot
	Layers.corner(frame, SIZES.Window.Corner)
	Layers.stroke(frame, COLORS.SlotStroke, SIZES.Outline)
	Layers.line(frame, SIZES.Outline, COLORS.SlotLine, SIZES.Slot.LineFade)
	local maxed, locked = buildIcon(frame, name, trove)
	local level, effect = buildInfo(frame, name, trove)
	local buy =
		Button.new(frame, { text = "", theme = "cash", style = "Glossy", onActivated = onBuy })
	Layers.own(trove, buy)
	buy.instance.Name = "BuyButton"
	buy.instance.AnchorPoint = Vector2.new(1, 0.5)
	buy.instance.Position = UDim2.new(1, -PANELS.Gap, 0.5, 0)
	buy.instance.Size = UDim2.fromOffset(ROW.Button.X, ROW.Button.Y)
	frame.Parent = list
	return { name = name, level = level, effect = effect, buy = buy, maxed = maxed, locked = locked }
end

-- Writes a row for the player's level and balance. An upgrade that needs a cart shows as locked
-- without one.
local function update(row: Row, levels: Economy.UpgradeLevels, coins: number, hasCart: boolean)
	-- Reason: UpgradeLevels has a field per upgrade name; read here by the row's name.
	local level = ((levels :: any) :: { [string]: number })[row.name]
	local config = CONFIGS[row.name]
	row.level.setText(`Lv {level}/{config.MaxLevel}`)
	local canBuy, reason =
		UpgradeRules.canBuy({ name = row.name, level = level, coins = coins, hasCart = hasCart })
	local price = UpgradeRules.price(row.name, level)
	row.maxed.Visible = reason == "max_level"
	-- The effect is that of the next level: at the top level there is none to show.
	row.effect.instance.Visible = reason ~= "max_level"
	row.locked.Visible = reason == "needs_cart"
	row.buy.setText(
		if reason == "max_level"
			then MAX_TEXT
			elseif reason == "needs_cart" then CART_TEXT
			else `Buy {Format.thousands(price or 0)}`
	)
	row.buy.setTheme(if reason == "max_level" or reason == "needs_cart" then "gray" else "cash")
	row.buy.setDisabled(not canBuy)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function UpgradesPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TITLE, header = "blue", icon = "Upgrades", panel = "Upgrades" }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, PANELS.Gap)
	local list = PanelWindow.scroller(window.body, "Rows", layout)
	local economy = ctx.EconomyControls
	local rows: { Row } = {}
	for order, name in Economy.UpgradeNames do
		table.insert(
			rows,
			buildRow(list, name, order, trove, function()
				economy.buy(name)
			end)
		)
	end
	local function refresh()
		for _, row in rows do
			update(row, economy.upgrades(), economy.coins(), ctx.CartControls.view() ~= nil)
		end
	end
	trove:Connect(economy.UpgradesChanged, refresh)
	trove:Connect(economy.CoinsChanged, refresh)
	trove:Connect(ctx.CartControls.Changed, refresh)
	refresh()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return UpgradesPanel
