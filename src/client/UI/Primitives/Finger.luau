--!strict
-- Finger: a drawn hand that shows what to press without a word (spec 012, BF and BH): held down on Capture
-- (Hud/CaptureGesture), and tapping the one button of a window that serves now.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Layers = require(script.Parent.Layers)

local LOOK = Theme.Guide.Finger
local TAPPING = "TapFinger"
-- The hand Roblox draws on its own prompts, which every player knows; it comes with the client.
local HAND = "rbxasset://textures/ui/Controls/TouchTapIcon.png"
-- Turned around, to come from the left: the right thumb is on the other side.
local TURNED = { Offset = Vector2.new(LOOK.Picture.X, 0), Size = LOOK.Picture * Vector2.new(-1, 1) }
table.freeze(TURNED)
-- Where the dark copies behind it go: they are its edge.
local EDGES: { Vector2 } = {
	Vector2.new(-LOOK.Edge, -LOOK.Edge),
	Vector2.new(LOOK.Edge, -LOOK.Edge),
	Vector2.new(-LOOK.Edge, LOOK.Edge),
	Vector2.new(LOOK.Edge, LOOK.Edge),
}
table.freeze(EDGES)

local Finger = {}

-- One copy of the hand under `parent`, `shift` px off its place.
local function drawHand(parent: Frame, name: string, shift: Vector2, color: Color3): ImageLabel
	local hand = Instance.new("ImageLabel")
	hand.Name = name
	hand.BackgroundTransparency = 1
	hand.Image = HAND
	hand.ImageColor3 = color
	hand.ImageRectOffset, hand.ImageRectSize = TURNED.Offset, TURNED.Size
	hand.Position = UDim2.fromOffset(shift.X, shift.Y)
	hand.Size = UDim2.fromScale(1, 1)
	hand.Parent = parent
	return hand
end

-- The hand on `button`, called `name` and owned by `trove`, white with a dark edge as the stickers, and the scale
-- that lifts it: it stands on the tip of its finger.
function Finger.new(button: GuiObject, name: string, trove: Packages.Trove): (Frame, UIScale)
	local finger: Frame = trove:Add(Layers.frame(name, nil))
	finger.AnchorPoint = LOOK.Tip
	finger.Size = UDim2.fromOffset(LOOK.Size.X, LOOK.Size.Y)
	finger.ZIndex = Layers.Z.Sticker + 1
	for _, shift in EDGES do
		drawHand(finger, "Edge", shift, Theme.Colors.StrokeDark)
	end
	local front = drawHand(finger, "Hand", Vector2.zero, Theme.Colors.White)
	front.ZIndex = 2
	local shade = Instance.new("UIGradient")
	shade.Color, shade.Rotation = LOOK.Color, 90
	shade.Parent = front
	local scale = Instance.new("UIScale")
	scale.Name = "Lift"
	scale.Parent = finger
	finger.Parent = button
	return finger, scale
end

-- A finger that taps `button`, on the middle of it, until `trove` is cleaned: it lifts as the button that pulses grows.
-- It is still for who wants less motion.
function Finger.tap(button: GuiObject, trove: Packages.Trove)
	local finger, lift = Finger.new(button, TAPPING, trove)
	finger.Position = LOOK.OnTile
	if not CameraShot.isStill() then
		local stop = Motion.pulse(lift, nil, LOOK.Lift)
		trove:Add(function()
			stop()
		end)
	end
end

return Finger
