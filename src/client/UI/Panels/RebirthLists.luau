--!strict
-- RebirthLists: the strip of the rebirth window with what a rebirth takes, red, an icon and a word each,
-- and beside it, green, what stays (spec 001, decision D21), in letters of one size.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)

local STRIP = ThemeWindows.Rebirth
-- Two lines of small text.
local WORDS = STRIP.Strip - 4
-- How far from the edge of each strip what follows its heading starts.
local ITEMS_AT = STRIP.LoseHeading + 1.5 * STRIP.Gap
local WORDS_AT = STRIP.KeepHeading + 1.5 * STRIP.Gap
local TEXTS = Copy.Panels.Rebirth
-- What goes: the icon and the word of each, and how much of the room it takes. "Speed" is the longest of the
-- three in Spanish and Portuguese.
local ITEMS: { { read icon: string, read text: string, read share: number } } = {
	{ icon = "Speed", text = TEXTS.LoseItems.Speed, share = 0.342 },
	{ icon = "Coin", text = TEXTS.LoseItems.Coins, share = 0.296 },
	{ icon = "Upgrades", text = TEXTS.LoseItems.Upgrades, share = 0.362 },
}
for _, item in ITEMS do
	table.freeze(item)
end
table.freeze(ITEMS)

local RebirthLists = {}

-- `text` in up to two lines, `left` px from the left edge of `room` and `width` px wide, or up to its
-- right edge.
local function write(
	room: Frame,
	props: { read text: string, read left: number, read width: number? },
	trove: Packages.Trove
)
	local label = Label.new(room, { text = props.text, size = "small", align = "left" })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, props.left, 0.5, 0)
	label.instance.Size = if props.width
		then UDim2.fromOffset(props.width, WORDS)
		else UDim2.new(1, -props.left, 0, WORDS)
	label.instance.ZIndex = Layers.Z.Text
end

-- The icon `icon` and, after it, `text`, across `room`.
local function sticker(room: Frame, icon: string, text: string, trove: Packages.Trove)
	local picture = Icon.new(room, { name = icon, size = STRIP.Item })
	Layers.own(trove, picture)
	picture.instance.AnchorPoint = Vector2.new(0, 0.5)
	picture.instance.Position = UDim2.fromScale(0, 0.5)
	picture.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	picture.instance.ZIndex = Layers.Z.Text
	write(room, { text = text, left = STRIP.Item + STRIP.Gap / 2 }, trove)
end

-- Builds the strip in `parent`, which it fills, owned by `trove`.
function RebirthLists.build(parent: Frame, trove: Packages.Trove)
	local lists = Theme.Colors.Lists
	local lose = Layers.frame("Lose", parent)
	lose.Size = UDim2.new(STRIP.Lose, -STRIP.Gap / 2, 1, 0)
	PanelCards.paint(lose, lists.Lose)
	write(lose, { text = TEXTS.Lose, left = STRIP.Gap, width = STRIP.LoseHeading }, trove)
	local items = Layers.frame("Items", lose)
	items.Position = UDim2.fromOffset(ITEMS_AT, 0)
	-- The last word stays off the edge.
	items.Size = UDim2.new(1, -ITEMS_AT - STRIP.Gap / 2, 1, 0)
	items.ZIndex = Layers.Z.Text
	local left = 0
	for _, item in ITEMS do
		local room = Layers.frame(item.icon, items)
		room.Position = UDim2.fromScale(left, 0)
		room.Size = UDim2.fromScale(item.share, 1)
		sticker(room, item.icon, item.text, trove)
		left += item.share
	end
	local keep = Layers.frame("Keep", parent)
	keep.AnchorPoint = Vector2.new(1, 0)
	keep.Position = UDim2.fromScale(1, 0)
	keep.Size = UDim2.new(1 - STRIP.Lose, -STRIP.Gap / 2, 1, 0)
	PanelCards.paint(keep, lists.Keep)
	write(keep, { text = TEXTS.Keep, left = STRIP.Gap, width = STRIP.KeepHeading }, trove)
	write(keep, { text = TEXTS.KeepItems, left = WORDS_AT }, trove)
end

return RebirthLists
