--!strict
-- Face: the bright surface of a button or of the header of a window, ported from Stud UI Clean.
-- A gradient under gloss, reflections and studs, a double bevel and a glow line along the
-- bottom, all in a CanvasGroup so that the whole face can fade when its piece is disabled.
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local Z = Layers.Z

-- The colors of a face: any button theme has them.
export type Colors = {
	read Face: ColorSequence,
	-- The dark streak among the reflections.
	read Outline: Color3,
	read Glow: Color3?,
	read Bevel: Color3?,
}

-- The layers of a face that change with its colors.
export type Parts = {
	read group: CanvasGroup,
	read fill: UIGradient,
	read streak: Frame?,
	read bevel: UIStroke,
	read glow: Frame,
}

local Face = {}

local function glowOf(parent: Instance, colors: Colors): Frame
	local glow = Layers.frame("Glow", nil)
	glow.AnchorPoint = Vector2.new(0, 1)
	glow.Position = UDim2.fromScale(0, 1)
	glow.Size = UDim2.new(1, 0, 0, SIZES.Glow.Height)
	glow.BackgroundColor3 = colors.Glow or COLORS.White
	glow.BackgroundTransparency = if colors.Glow then SIZES.Glow.Fade else SIZES.Glow.Faint
	glow.ZIndex = Z.Line
	glow.Parent = parent
	return glow
end

local function glossOf(parent: Instance)
	local gloss = Layers.frame("Gloss", nil)
	gloss.BackgroundTransparency = 0
	gloss.BackgroundColor3 = COLORS.White
	gloss.Size = UDim2.fromScale(1, SIZES.Gloss.Height)
	gloss.ZIndex = Z.Gloss
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new(SIZES.Gloss.Fade, 1)
	gradient.Parent = gloss
	gloss.Parent = parent
end

-- Builds a face inside `parent`. The caller gives its group a size and a place.
function Face.new(parent: Instance, shape: Theme.FaceShape, colors: Colors): Parts
	local group = Instance.new("CanvasGroup")
	group.Name = "Face"
	group.BackgroundTransparency = 1
	group.BorderSizePixel = 0
	Layers.corner(group, shape.Corner)
	local fill = Layers.fill(group, colors.Face, if shape.Gloss then SIZES.Gloss.Turn else nil)
	if shape.Gloss then
		glossOf(group)
	end
	local streak: Frame? = nil
	for index, shine in shape.Shines do
		local layer =
			Layers.shine(group, shine, if index == 1 then COLORS.White else colors.Outline)
		streak = if index == 1 then streak else layer
	end
	if shape.Studs then
		Layers.studs(group, true)
	end
	local bevel =
		Layers.line(group, SIZES.Bevel.Inset, colors.Bevel or COLORS.White, SIZES.Bevel.Fade)
	Layers.line(group, 2 * SIZES.Bevel.Inset, COLORS.White, SIZES.Bevel.Faint)
	local glow = glowOf(group, colors)
	group.Parent = parent
	return table.freeze({ group = group, fill = fill, streak = streak, bevel = bevel, glow = glow })
end

-- Gives a face the colors of another theme.
function Face.recolor(face: Parts, colors: Colors)
	face.fill.Color = colors.Face
	face.bevel.Color = colors.Bevel or COLORS.White
	face.glow.BackgroundColor3 = colors.Glow or COLORS.White
	face.glow.BackgroundTransparency = if colors.Glow then SIZES.Glow.Fade else SIZES.Glow.Faint
	if face.streak then
		face.streak.BackgroundColor3 = colors.Outline
	end
end

return Face
