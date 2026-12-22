--!strict
-- Glyph: figures drawn with frames in the style of the uploaded icons, light shapes with a thick
-- dark outline, for the names of Assets.Icons whose image nobody uploaded yet (GlyphFigures). Icon
-- falls back on them, so a player never reads a letter where a cart should be.
local Theme = require(script.Parent.Parent.Theme)
local GlyphFigures = require(script.Parent.GlyphFigures)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local CENTER = Vector2.new(0.5, 0.5)
-- The outline of a shape, as a share of the side of the icon.
local OUTLINE = 0.045

local Glyph = {}

-- Fills `frame` with `text`, light with an outline or of ink, for an icon of `size` px.
local function drawLetters(frame: Frame, text: string, isInk: boolean, size: number)
	local letters = Layers.text(frame, {
		name = "Letters",
		text = text,
		font = Theme.Fonts.Hud,
		size = size,
		stroke = if isInk then 0 else math.max(1, size * OUTLINE),
		tint = COLORS.StrokeDark,
		extruded = false,
		fill = if isInk then nil else COLORS.TextFill,
	})
	if isInk then
		letters.front.TextColor3 = COLORS.StrokeDark
	end
end

-- One shape of a figure in `parent`, at `order` from the back, for an icon of `size` px.
local function drawShape(parent: Frame, shape: GlyphFigures.Shape, order: number, size: number)
	local frame = Layers.frame("Shape", nil)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(shape.x, shape.y)
	frame.Size = UDim2.fromScale(shape.w, shape.h)
	frame.Rotation = shape.turn
	frame.ZIndex = order
	if shape.text then
		drawLetters(frame, shape.text, shape.look == "ink", size)
		frame.Parent = parent
		return
	end
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = COLORS.StrokeDark
	if shape.round > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(shape.round, 0)
		corner.Parent = frame
	end
	if shape.look ~= "ink" then
		Layers.paint(frame, COLORS.TextFill)
	end
	if shape.look == "light" then
		Layers.stroke(frame, COLORS.StrokeDark, math.max(1, size * OUTLINE))
	end
	frame.Parent = parent
end

-- Draws the figure of `name` over `parent`, an icon of `size` px, and returns whether there is one.
function Glyph.draw(parent: Frame, name: string, size: number): boolean
	local figure = GlyphFigures[name]
	if figure == nil then
		return false
	end
	local holder = Layers.frame("Glyph", nil)
	for order, shape in figure do
		drawShape(holder, shape, order, size)
	end
	holder.Parent = parent
	return true
end

return Glyph
