--!strict
-- RebirthLists: the pieces of the rebirth panel that only show: a reward row, an icon as a tilted
-- sticker before its text, and the column at the right with what a rebirth takes and what stays
-- (spec, decision D21), each heading over its items.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local REBIRTH = Theme.Progress.Rebirth
local SMALL = SIZES.Text.small.Height

-- Each list: its heading, the icon of the heading and its items, top to bottom.
type List = { read heading: string, read icon: string, read items: { string } }

local LISTS: { List } = {
	{
		heading = "You lose",
		icon = "Lock",
		items = { "Speed", "Coins (bought ones too)", "Coins on your pen", "Upgrades (not Pen)" },
	},
	{
		heading = "You keep",
		icon = "Check",
		items = { "Beasts", "Pen space", "Carts", "Biomes", "Passes" },
	},
}
table.freeze(LISTS)

export type Reward = {
	read instance: Frame,
	read setText: (text: string) -> (),
}

local RebirthLists = {}

-- A row of `parent` at `order`: the icon `icon` as a tilted sticker and a label after it, owned by
-- `trove`.
function RebirthLists.reward(
	parent: Instance,
	trove: Packages.Trove,
	icon: string,
	order: number
): Reward
	local row = Layers.frame(`{icon}Reward`, parent)
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, REBIRTH.Row)
	local sticker = Icon.new(row, { name = icon, size = REBIRTH.Icon })
	Layers.own(trove, sticker)
	sticker.instance.AnchorPoint = Vector2.new(0, 0.5)
	sticker.instance.Position = UDim2.fromScale(0, 0.5)
	sticker.instance.Rotation = SIZES.WindowIcon.Tilt
	local label = Label.new(row, { text = "", size = "body", align = "left" })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, REBIRTH.Icon + PANELS.Gap, 0.5, 0)
	label.instance.Size = UDim2.new(1, -(REBIRTH.Icon + PANELS.Gap), 0, SIZES.Text.body.Height)
	return table.freeze({ instance = row, setText = label.setText })
end

-- The panel of the column: dark glass with studs and a light inner line, like a slot.
local function buildPanel(body: Frame): Frame
	local panel = Layers.frame("Lists", body)
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -PANELS.Padding, 0, PANELS.Padding)
	panel.Size = UDim2.new(1 - REBIRTH.Split, -PANELS.Padding, 1, -2 * PANELS.Padding)
	panel.BackgroundTransparency = SIZES.Slot.Fade
	panel.BackgroundColor3 = COLORS.Slot
	Layers.corner(panel, SIZES.Window.Corner)
	Layers.stroke(panel, COLORS.SlotStroke, SIZES.Slot.Stroke)
	Layers.studs(panel, true)
	Layers.line(panel, SIZES.Slot.Inset / 2, COLORS.SlotLine, SIZES.Slot.LineFade)
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, PANELS.Gap / 2)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, PANELS.Padding)
	padding.PaddingLeft = UDim.new(0, PANELS.Padding)
	padding.PaddingRight = UDim.new(0, PANELS.Gap)
	padding.Parent = panel
	return panel
end

-- Builds the column of what a rebirth takes and keeps at the right of `body`, owned by `trove`.
function RebirthLists.build(body: Frame, trove: Packages.Trove)
	local panel = buildPanel(body)
	local order = 0
	for _, list in LISTS do
		order += 1
		RebirthLists.reward(panel, trove, list.icon, order).setText(list.heading)
		for _, item in list.items do
			order += 1
			local label = Label.new(panel, { text = item, size = "small", align = "left" })
			Layers.own(trove, label)
			label.instance.LayoutOrder = order
			label.instance.Size = UDim2.new(1, 0, 0, SMALL)
		end
	end
end

return RebirthLists
