--!strict
-- RebirthLists: the pieces of the rebirth panel that only show: a reward, an icon as a tilted sticker
-- before its text, and the two cards with what a rebirth takes and what stays (spec, decision D21),
-- side by side: red and with a padlock what goes, green and with a check what stays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local REBIRTH = Theme.Progress.Rebirth
local SMALL = SIZES.Text.small.Height
local TEXTS = Copy.Panels.Rebirth

-- Each card, left to right: its key in Theme.Colors.Lists, its heading, the icon of the heading, its
-- items and in how many columns they go.
type List = {
	read name: string,
	read heading: string,
	read icon: string,
	read items: { string },
	read columns: number,
}

local LISTS: { List } = {
	{ name = "Lose", heading = TEXTS.Lose, icon = "Lock", items = TEXTS.LoseItems, columns = 1 },
	{ name = "Keep", heading = TEXTS.Keep, icon = "Check", items = TEXTS.KeepItems, columns = 2 },
}
table.freeze(LISTS)

export type Reward = {
	read instance: Frame,
	read setText: (text: string) -> (),
}

local RebirthLists = {}

-- The icon `icon`, `size` px, as a tilted sticker at the left of `row`, and a label of `text` after it.
local function sticker(
	row: Frame,
	icon: string,
	size: number,
	text: Label.Size,
	trove: Packages.Trove
): Label.Handle
	local picture = Icon.new(row, { name = icon, size = size })
	Layers.own(trove, picture)
	picture.instance.AnchorPoint = Vector2.new(0, 0.5)
	picture.instance.Position = UDim2.new(0, PANELS.Gap / 2, 0.5, 0)
	picture.instance.Rotation = SIZES.WindowIcon.Tilt
	picture.instance.ZIndex = Layers.Z.Icon
	local left = size + 1.5 * PANELS.Gap
	local label = Label.new(row, { text = "", size = text, align = "left" })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, left, 0.5, 0)
	label.instance.Size = UDim2.new(1, -left, 0, SIZES.Text[text].Height)
	label.instance.ZIndex = Layers.Z.Text
	return label
end

-- A reward in `parent`, owned by `trove`: the icon `icon` and the text it is given.
function RebirthLists.reward(parent: Instance, icon: string, trove: Packages.Trove): Reward
	local row: Frame = trove:Add(Layers.frame(`{icon}Reward`, parent))
	local label = sticker(row, icon, REBIRTH.Icon, "body", trove)
	return table.freeze({ instance = row, setText = label.setText })
end

-- The card of `list` in `parent`; returns the function that places what is in it.
local function buildCard(
	parent: Frame,
	list: List,
	order: number,
	trove: Packages.Trove
): (compact: boolean) -> ()
	local card = Layers.frame(list.name, parent)
	card.Position = UDim2.new((order - 1) / #LISTS, (order - 1) * PANELS.Gap / 2, 0, 0)
	card.Size = UDim2.new(1 / #LISTS, -PANELS.Gap / 2, 1, 0)
	PanelWindow.dress(card)
	local heading = Layers.frame("Heading", card)
	heading.BackgroundTransparency = 0
	Layers.corner(heading, SIZES.Window.Corner)
	Layers.paint(heading, COLORS.Lists[list.name])
	Layers.stroke(heading, COLORS.StrokeDark, SIZES.Outline)
	Layers.studs(heading, true)
	sticker(heading, list.icon, REBIRTH.Badge, "body", trove).setText(list.heading)
	local items = {}
	for index, text in list.items do
		local item = Label.new(card, { text = text, size = "small", align = "left" })
		Layers.own(trove, item)
		item.instance.ZIndex = Layers.Z.Text
		items[index] = item.instance
	end
	return function(compact: boolean)
		local look = if compact then REBIRTH.Compact else REBIRTH.Wide
		heading.Size = UDim2.new(1, 0, 0, look.Heading)
		for index, item in items do
			local column = (index - 1) % list.columns
			local row = (index - 1 - column) / list.columns
			local top = look.Heading + row * look.Line + (look.Line - SMALL) / 2
			item.Position = UDim2.new(column / list.columns, 1.5 * PANELS.Gap, 0, top)
			item.Size = UDim2.new(1 / list.columns, -2 * PANELS.Gap, 0, SMALL)
		end
	end
end

-- Builds both cards in `parent`, which they fill, owned by `trove`. Returns the function that places
-- what is in them, lower on a phone, where all of it must be in sight.
function RebirthLists.build(parent: Frame, trove: Packages.Trove): (compact: boolean) -> ()
	local places = {}
	for order, list in LISTS do
		places[order] = buildCard(parent, list, order, trove)
	end
	return function(compact: boolean)
		for _, place in places do
			place(compact)
		end
	end
end

return RebirthLists
