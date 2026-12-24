--!strict
-- RebirthLists: the strip of the rebirth window with what a rebirth takes, red, an icon and a word each,
-- and beside it, green, what stays (spec 001, decision D21).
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
local SMALL = Theme.Sizes.Text.small.Height
local TEXTS = Copy.Panels.Rebirth
-- What goes: the icon and the word of each, and how much of the room it takes.
local ITEMS: { { read icon: string, read text: string, read share: number } } = {
	{ icon = "Speed", text = TEXTS.LoseItems.Speed, share = 0.3 },
	{ icon = "Coin", text = TEXTS.LoseItems.Coins, share = 0.29 },
	{ icon = "Upgrades", text = TEXTS.LoseItems.Upgrades, share = 0.41 },
}
for _, item in ITEMS do
	table.freeze(item)
end
table.freeze(ITEMS)

local RebirthLists = {}

-- The icon `icon` and, after it, `text` in up to `lines` lines, across `room`.
local function sticker(
	room: Frame,
	icon: string,
	words: { read text: string, read lines: number },
	trove: Packages.Trove
)
	local picture = Icon.new(room, { name = icon, size = STRIP.Item })
	Layers.own(trove, picture)
	picture.instance.AnchorPoint = Vector2.new(0, 0.5)
	picture.instance.Position = UDim2.fromScale(0, 0.5)
	picture.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	picture.instance.ZIndex = Layers.Z.Text
	local left = STRIP.Item + STRIP.Gap / 2
	local label = Label.new(room, { text = words.text, size = "small", align = "left" })
	Layers.own(trove, label)
	label.instance.AnchorPoint = Vector2.new(0, 0.5)
	label.instance.Position = UDim2.new(0, left, 0.5, 0)
	label.instance.Size = UDim2.new(1, -left, 0, math.min(words.lines * SMALL, STRIP.Strip - 4))
	label.instance.ZIndex = Layers.Z.Text
end

-- Builds the strip in `parent`, which it fills, owned by `trove`.
function RebirthLists.build(parent: Frame, trove: Packages.Trove)
	local lists = Theme.Colors.Lists
	local lose = Layers.frame("Lose", parent)
	lose.Size = UDim2.new(STRIP.Lose, -STRIP.Gap / 2, 1, 0)
	PanelCards.paint(lose, lists.Lose)
	local heading = Label.new(lose, { text = TEXTS.Lose, size = "small" })
	Layers.own(trove, heading)
	heading.instance.AnchorPoint = Vector2.new(0, 0.5)
	heading.instance.Position = UDim2.fromScale(0, 0.5)
	heading.instance.Size = UDim2.fromOffset(STRIP.Heading, SMALL)
	heading.instance.ZIndex = Layers.Z.Text
	local items = Layers.frame("Items", lose)
	items.Position = UDim2.fromOffset(STRIP.Heading, 0)
	items.Size = UDim2.new(1, -STRIP.Heading - STRIP.Gap / 2, 1, 0)
	items.ZIndex = Layers.Z.Text
	local left = 0
	for _, item in ITEMS do
		local room = Layers.frame(item.icon, items)
		room.Position = UDim2.fromScale(left, 0)
		room.Size = UDim2.fromScale(item.share, 1)
		sticker(room, item.icon, { text = item.text, lines = 1 }, trove)
		left += item.share
	end
	local keep = Layers.frame("Keep", parent)
	keep.AnchorPoint = Vector2.new(1, 0)
	keep.Position = UDim2.fromScale(1, 0)
	keep.Size = UDim2.new(1 - STRIP.Lose, -STRIP.Gap / 2, 1, 0)
	PanelCards.paint(keep, lists.Keep)
	local room = Layers.frame("Room", keep)
	room.Position = UDim2.fromOffset(STRIP.Gap, 0)
	room.Size = UDim2.new(1, -1.5 * STRIP.Gap, 1, 0)
	room.ZIndex = Layers.Z.Text
	sticker(room, "Check", { text = TEXTS.Keep, lines = 2 }, trove)
end

return RebirthLists
