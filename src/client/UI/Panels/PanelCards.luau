--!strict
-- PanelCards: the large cards of the windows of the upgrades, the rebirth, the pen and the biomes, and the
-- shelf that holds them in a row and goes on to the right.
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local SHELF = ThemeWindows.Shelf
local PILL = ThemeWindows.Pill
local CENTER = Vector2.new(0.5, 0.5)

-- The place a list gives a card and, over all of it, its face: what is drawn, which turns and grows
-- without moving its neighbors. `paint` holds its colors.
export type Card = { read place: Frame, read face: Frame, read paint: UIGradient }

local PanelCards = {}

-- Paints `face` with `colors` under studs and reflections, inside a dark outline and a light line.
function PanelCards.paint(face: Frame, colors: ColorSequence): UIGradient
	Layers.corner(face, SIZES.Window.Corner)
	Layers.stroke(face, COLORS.StrokeDark, SIZES.Slot.Stroke)
	local gradient = Layers.paint(face, colors)
	for _, shine in SIZES.Buttons.Stud.Face.Shines do
		Layers.shine(face, shine, COLORS.White)
	end
	Layers.studs(face, true)
	Layers.line(face, SIZES.Slot.Inset / 2, COLORS.White, SIZES.Bevel.Fade)
	return gradient
end

-- A card named `name` of `size` in `parent`, painted with `colors`.
function PanelCards.new(parent: Instance, name: string, size: UDim2, colors: ColorSequence): Card
	local place = Layers.frame(name, nil)
	place.Size = size
	local face = Layers.frame("Face", place)
	face.AnchorPoint = CENTER
	face.Position = UDim2.fromScale(0.5, 0.5)
	local paint = PanelCards.paint(face, colors)
	place.Parent = parent
	return table.freeze({ place = place, face = face, paint = paint })
end

-- A dark pill in `parent`, for the words that go over a card.
function PanelCards.pill(parent: Instance, name: string): Frame
	local pill = Layers.frame(name, parent)
	pill.BackgroundTransparency = PILL.Fade
	pill.BackgroundColor3 = COLORS.Slot
	pill.ZIndex = Layers.Z.Shadow
	Layers.corner(pill, PILL.Corner)
	Layers.stroke(pill, COLORS.StrokeDark, SIZES.Outline)
	return pill
end

-- A row of cards that scrolls to the sides inside `parent`.
function PanelCards.shelf(parent: Instance, name: string): ScrollingFrame
	local shelf = Instance.new("ScrollingFrame")
	shelf.Name = name
	shelf.BackgroundTransparency = 1
	shelf.BorderSizePixel = 0
	shelf.Size = UDim2.fromScale(1, 1)
	shelf.AutomaticCanvasSize = Enum.AutomaticSize.X
	shelf.CanvasSize = UDim2.new()
	shelf.ScrollingDirection = Enum.ScrollingDirection.X
	shelf.ScrollBarThickness = SHELF.Bar
	shelf.ScrollBarImageColor3 = COLORS.Highlight
	shelf.SelectionGroup = true
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, SHELF.Gap)
	layout.Parent = shelf
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, SHELF.Inset)
	padding.PaddingBottom = UDim.new(0, SHELF.Inset + SHELF.Bar)
	padding.PaddingLeft = UDim.new(0, SHELF.Inset)
	padding.PaddingRight = UDim.new(0, SHELF.Inset)
	padding.Parent = shelf
	shelf.Parent = parent
	return shelf
end

return PanelCards
