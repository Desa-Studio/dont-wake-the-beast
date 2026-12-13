--!strict
-- PenColumn: the column at the right of the pen panel: how full the pen is, the beast the player
-- chose with what it makes, and the button that sells it, which turns red while it waits for the
-- press that confirms.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local CAPTION = "Pen space"
local HINT = "Pick a beast to sell it."
local SELL_THEME = "cash"
local CONFIRM_THEME = "red"

export type Column = {
	-- The scale of the sale button's holder: what pulses while a sale waits for confirmation.
	read sellScale: UIScale,
	read setCount: (text: string) -> (),
	-- Shows `entry` as the chosen beast, or the hint when nil; `confirming` asks for the second press.
	read show: (entry: Economy.PenEntry?, confirming: boolean) -> (),
}

local PenColumn = {}

-- The panel of the column: dark glass with studs and a light inner line, like a slot.
local function buildPanel(body: Frame): Frame
	local panel = Layers.frame("Detail", body)
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -PANELS.Padding, 0, PANELS.Padding)
	panel.Size = UDim2.new(0, PANELS.Detail, 1, -2 * PANELS.Padding)
	panel.BackgroundTransparency = SIZES.Slot.Fade
	panel.BackgroundColor3 = COLORS.Slot
	Layers.corner(panel, SIZES.Window.Corner)
	Layers.stroke(panel, COLORS.SlotStroke, SIZES.Slot.Stroke)
	Layers.studs(panel, true)
	Layers.line(panel, SIZES.Slot.Inset / 2, COLORS.SlotLine, SIZES.Slot.LineFade)
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, PANELS.Gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, PANELS.Padding)
	padding.PaddingLeft = UDim.new(0, PANELS.Gap)
	padding.PaddingRight = UDim.new(0, PANELS.Gap)
	padding.Parent = panel
	return panel
end

-- A label of `size` in the column, at `order` from the top, owned by `trove`.
local function line(
	panel: Frame,
	trove: Packages.Trove,
	size: Label.Size,
	order: number
): Label.Handle
	local label = Label.new(panel, { text = "", size = size })
	Layers.own(trove, label)
	label.instance.LayoutOrder = order
	return label
end

-- The holder of the sale button, which scales as one when it pulses, and the button.
local function buildSell(
	panel: Frame,
	trove: Packages.Trove,
	onSell: () -> ()
): (UIScale, Button.Handle)
	local shape = SIZES.Buttons.Glossy
	local holder = Layers.frame("SellHolder", panel)
	holder.LayoutOrder = 10
	holder.Size = UDim2.new(1, 0, 0, shape.Size.Y + PANELS.Gap)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local sell = Button.new(
		holder,
		{ text = "", theme = SELL_THEME, style = "Glossy", onActivated = onSell }
	)
	Layers.own(trove, sell)
	sell.instance.Name = "SellButton"
	sell.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	sell.instance.Position = UDim2.fromScale(0.5, 0.5)
	sell.instance.Size = UDim2.new(1, 0, 0, shape.Size.Y)
	return scale, sell
end

-- Builds the column in `body`, owned by `trove`; the sale button calls `onSell`.
function PenColumn.new(body: Frame, trove: Packages.Trove, onSell: () -> ()): Column
	local panel = buildPanel(body)
	line(panel, trove, "small", 1).setText(CAPTION)
	local count = line(panel, trove, "title", 2)
	count.instance.Name = "Count"
	local name = line(panel, trove, "body", 3)
	local rate = line(panel, trove, "small", 4)
	local hint = line(panel, trove, "small", 5)
	hint.setText(HINT)
	local scale, sell = buildSell(panel, trove, onSell)

	return table.freeze({
		sellScale = scale,
		setCount = count.setText,
		show = function(entry: Economy.PenEntry?, confirming: boolean)
			hint.instance.Visible = entry == nil
			sell.instance.Visible = entry ~= nil
			name.setText(if entry then PanelWindow.nameOf(entry) else "")
			rate.setText(if entry then PanelWindow.rateOf(entry) else "")
			if entry then
				local text = PanelWindow.sellText(entry)
				sell.setText(if confirming then `Sure? {text}` else text)
				sell.setTheme(if confirming then CONFIRM_THEME else SELL_THEME)
			end
		end,
	})
end

return PenColumn
