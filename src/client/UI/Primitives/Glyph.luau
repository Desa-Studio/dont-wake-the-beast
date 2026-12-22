--!strict
-- Glyph: figures drawn with frames in the style of the uploaded icons, light shapes with a thick
-- dark outline, for the names of Assets.Icons whose image nobody uploaded yet. Icon falls back on
-- them, so a player never reads a letter where a cart should be.
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local CENTER = Vector2.new(0.5, 0.5)
-- The outline of a shape, as a share of the side of the icon.
local OUTLINE = 0.045

-- One shape: its center and its size as shares of the side of the icon, how round its corners are
-- (0.5 makes a circle or a pill) and how many degrees it turns. A dark one is ink: it has no outline.
type Shape = {
	read x: number,
	read y: number,
	read w: number,
	read h: number,
	read round: number,
	read turn: number,
	read ink: boolean,
}

-- A shape from its place, which is x, y, width and height.
local function shapeOf(ink: boolean, place: { number }, round: number?, turn: number?): Shape
	return table.freeze({
		x = place[1],
		y = place[2],
		w = place[3],
		h = place[4],
		round = round or 0,
		turn = turn or 0,
		ink = ink,
	})
end

local function light(place: { number }, round: number?, turn: number?): Shape
	return shapeOf(false, place, round, turn)
end

local function ink(place: { number }, round: number?): Shape
	return shapeOf(true, place, round)
end

-- The figures, each from the back to the front.
local FIGURES: { [string]: { Shape } } = {
	-- A wagon with its pole, its slats and two wheels.
	Cart = {
		light({ 0.13, 0.34, 0.3, 0.08 }, 0.5, 40),
		light({ 0.55, 0.46, 0.7, 0.36 }, 0.15),
		ink({ 0.38, 0.45, 0.045, 0.2 }, 0.5),
		ink({ 0.55, 0.45, 0.045, 0.2 }, 0.5),
		ink({ 0.72, 0.45, 0.045, 0.2 }, 0.5),
		light({ 0.36, 0.74, 0.28, 0.28 }, 0.5),
		light({ 0.75, 0.74, 0.28, 0.28 }, 0.5),
		ink({ 0.36, 0.74, 0.09, 0.09 }, 0.5),
		ink({ 0.75, 0.74, 0.09, 0.09 }, 0.5),
	},
	-- A flower with a leaf.
	Meadow = {
		light({ 0.5, 0.77, 0.08, 0.36 }, 0.5),
		light({ 0.65, 0.78, 0.26, 0.13 }, 0.5, -28),
		light({ 0.5, 0.18, 0.27, 0.27 }, 0.5),
		light({ 0.7, 0.32, 0.27, 0.27 }, 0.5),
		light({ 0.62, 0.54, 0.27, 0.27 }, 0.5),
		light({ 0.38, 0.54, 0.27, 0.27 }, 0.5),
		light({ 0.3, 0.32, 0.27, 0.27 }, 0.5),
		ink({ 0.5, 0.38, 0.22, 0.22 }, 0.5),
	},
	-- Two cattails over a pool.
	Swamp = {
		light({ 0.36, 0.55, 0.07, 0.62 }, 0.5),
		light({ 0.64, 0.62, 0.07, 0.5 }, 0.5),
		light({ 0.36, 0.27, 0.19, 0.38 }, 0.5),
		light({ 0.64, 0.41, 0.19, 0.34 }, 0.5),
		light({ 0.5, 0.85, 0.86, 0.2 }, 0.5),
		ink({ 0.38, 0.85, 0.2, 0.045 }, 0.5),
		ink({ 0.68, 0.85, 0.12, 0.045 }, 0.5),
	},
	-- Two mesas on the ground.
	Canyon = {
		light({ 0.74, 0.7, 0.28, 0.32 }),
		light({ 0.74, 0.51, 0.38, 0.13 }, 0.25),
		light({ 0.35, 0.58, 0.4, 0.56 }),
		light({ 0.35, 0.25, 0.52, 0.16 }, 0.25),
		ink({ 0.35, 0.47, 0.24, 0.045 }, 0.5),
		ink({ 0.35, 0.62, 0.24, 0.045 }, 0.5),
		light({ 0.5, 0.87, 0.92, 0.13 }, 0.5),
	},
	-- A medal: a star of eight points, made of two squares, around a gem.
	Legendary = {
		light({ 0.5, 0.5, 0.58, 0.58 }, 0.08),
		light({ 0.5, 0.5, 0.58, 0.58 }, 0.08, 45),
		ink({ 0.5, 0.5, 0.36, 0.36 }, 0.5),
		light({ 0.5, 0.5, 0.2, 0.2 }, 0.5),
	},
}
table.freeze(FIGURES)

local Glyph = {}

-- One shape of a figure in `parent`, at `order` from the back, for an icon of `size` px.
local function drawShape(parent: Frame, shape: Shape, order: number, size: number)
	local frame = Layers.frame("Shape", nil)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(shape.x, shape.y)
	frame.Size = UDim2.fromScale(shape.w, shape.h)
	frame.Rotation = shape.turn
	frame.ZIndex = order
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = COLORS.StrokeDark
	if shape.round > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(shape.round, 0)
		corner.Parent = frame
	end
	if not shape.ink then
		Layers.paint(frame, COLORS.TextFill)
		Layers.stroke(frame, COLORS.StrokeDark, math.max(1, size * OUTLINE))
	end
	frame.Parent = parent
end

-- Draws the figure of `name` over `parent`, an icon of `size` px, and returns whether there is one.
function Glyph.draw(parent: Frame, name: string, size: number): boolean
	local figure = FIGURES[name]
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
