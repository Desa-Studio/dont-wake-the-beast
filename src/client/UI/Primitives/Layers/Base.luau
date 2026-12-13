--!strict
-- Base: the smallest layers every other layer is built from, an empty frame, rounded corners and
-- an outline, and the order of the layers of a piece. Layers and Layers/Text both build on it.

local Base = {}

-- A size that covers the whole parent.
Base.FULL = UDim2.fromScale(1, 1)

-- The order of the layers of a piece, from the back to the front. An icon goes over the
-- background of its piece; a sticker, over everything of the piece it is stuck on.
Base.Z = table.freeze({
	Fill = 1,
	Gloss = 2,
	Icon = 2,
	Shine = 3,
	Studs = 4,
	Line = 5,
	Shadow = 6,
	Text = 7,
	Sticker = 8,
})

-- A frame that covers its parent and draws nothing but what is put in it.
function Base.frame(name: string, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = Base.FULL
	frame.Parent = parent
	return frame
end

-- Rounds the corners of `parent`; a radius of 0 or less leaves them sharp.
function Base.corner(parent: Instance, radius: number)
	if radius <= 0 then
		return
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

-- An outline around `parent`.
function Base.stroke(parent: Instance, color: Color3, thickness: number, fade: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = fade or 0
	stroke.Parent = parent
	return stroke
end

return table.freeze(Base)
