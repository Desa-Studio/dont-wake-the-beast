--!strict
-- CaptureRing: the outline around the Capture button that fills over the hold: the finger that holds
-- the button covers its middle, and the ring stays in sight around it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)

local NAME = "CaptureRing"
local PLACE = Theme.Guide.Hold
-- Half of the gradient shows and half does not, with a hard edge that the offset moves.
local EDGE = 0.001
local HALF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.5 + EDGE, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local CaptureRing = {}

-- Puts the ring around `button`, owned by `trove`, and returns the function that shows how much of the
-- hold is done, from 0 to 1; with 0 there is no ring.
function CaptureRing.new(button: GuiObject, trove: Packages.Trove): (value: number) -> ()
	local track: Frame = trove:Add(Layers.frame(NAME, nil))
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.5)
	track.Size = UDim2.new(1, 2 * PLACE.Gap, 1, 2 * PLACE.Gap)
	track.Visible = false
	track.ZIndex = Layers.Z.Sticker
	Layers.corner(track, PLACE.Corner)
	Layers.stroke(track, Theme.Colors.StrokeDark, PLACE.Stroke + 2 * PLACE.Edge)
	local fill = Layers.frame("Fill", track)
	Layers.corner(fill, PLACE.Corner)
	local gradient = Instance.new("UIGradient")
	gradient.Color = PLACE.Color
	gradient.Transparency = HALF
	gradient.Parent = Layers.stroke(fill, Theme.Colors.White, PLACE.Stroke)
	track.Parent = button
	return function(value: number)
		track.Visible = value > 0
		gradient.Offset = Vector2.new(value - 0.5, 0)
	end
end

return CaptureRing
