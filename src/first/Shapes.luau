--!strict
-- Shapes: the plain frames the cover is drawn with, which need no image, no package and no module of the interface:
-- none of that has come yet.
local CENTER = Vector2.new(0.5, 0.5)

local Shapes = {}

-- A frame named `name` that draws nothing, in `parent`.
function Shapes.frame(name: string, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

-- A shape of `color` as large as the share `size` of what will hold it, its middle at the share `at`: `round`, 1 for
-- an oval, says how much of its corners is cut.
function Shapes.oval(name: string, at: Vector2, size: Vector2, color: Color3, round: number?): Frame
	local frame = Shapes.frame(name, nil)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromScale(at.X, at.Y)
	frame.Size = UDim2.fromScale(size.X, size.Y)
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(round or 1, 0)
	corner.Parent = frame
	return frame
end

-- Draws a line of `color` and `px` around `frame`, or around the letters of a text, and returns it.
function Shapes.outline(frame: GuiObject, color: Color3, px: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = px
	stroke.Parent = frame
	return stroke
end

return Shapes
