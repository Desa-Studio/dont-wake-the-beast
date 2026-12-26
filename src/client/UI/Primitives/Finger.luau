--!strict
-- Finger: a drawn hand that shows what to press without a word (spec 012, BF and BH): held down on Capture
-- (Hud/CaptureGesture), and tapping the one button of a window that serves now.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local Button = require(script.Parent.Button)
local Layers = require(script.Parent.Layers)

local LOOK = Theme.Guide.Finger
local TAPPING = "TapFinger"
-- The hand Roblox draws on its own prompts, which every player knows; it comes with the client.
local HAND = "rbxasset://textures/ui/Controls/TouchTapIcon.png"
-- Turned around, to come from the left: the right thumb is on the other side.
local TURNED = { Offset = Vector2.new(LOOK.Picture.X, 0), Size = LOOK.Picture * Vector2.new(-1, 1) }
table.freeze(TURNED)
-- And upside down, to come from over what it taps: under that is what it must not cover.
local FROM_ABOVE = { Offset = LOOK.Picture, Size = -LOOK.Picture }
table.freeze(FROM_ABOVE)
local HAND_NAME = "TapHand"
-- Where the dark copies behind it go: they are its edge.
local EDGES: { Vector2 } = {
	Vector2.new(-LOOK.Edge, -LOOK.Edge),
	Vector2.new(LOOK.Edge, -LOOK.Edge),
	Vector2.new(-LOOK.Edge, LOOK.Edge),
	Vector2.new(LOOK.Edge, LOOK.Edge),
}
table.freeze(EDGES)

local Finger = {}

-- One copy of the hand under `parent`, `shift` px off its place, turned as `cut` says.
local function drawHand(
	parent: Frame,
	name: string,
	shift: Vector2,
	color: Color3,
	cut: typeof(TURNED)
): ImageLabel
	local hand = Instance.new("ImageLabel")
	hand.Name = name
	hand.BackgroundTransparency = 1
	hand.Image = HAND
	hand.ImageColor3 = color
	hand.ImageRectOffset, hand.ImageRectSize = cut.Offset, cut.Size
	hand.Position = UDim2.fromOffset(shift.X, shift.Y)
	hand.Size = UDim2.fromScale(1, 1)
	hand.Parent = parent
	return hand
end

-- The hand on `button`, called `name` and owned by `trove`, white with a dark edge as the stickers, and the scale
-- that lifts it: it stands on the tip of its finger. It comes from below or `fromAbove`.
function Finger.new(
	button: GuiObject,
	name: string,
	trove: Packages.Trove,
	fromAbove: boolean?
): (Frame, UIScale)
	local cut = if fromAbove then FROM_ABOVE else TURNED
	local finger: Frame = trove:Add(Layers.frame(name, nil))
	finger.AnchorPoint = if fromAbove then Vector2.new(LOOK.Tip.X, 1 - LOOK.Tip.Y) else LOOK.Tip
	finger.Size = UDim2.fromOffset(LOOK.Size.X, LOOK.Size.Y)
	finger.ZIndex = Layers.Z.Sticker + 1
	for _, shift in EDGES do
		drawHand(finger, "Edge", shift, Theme.Colors.StrokeDark, cut)
	end
	local front = drawHand(finger, "Hand", Vector2.zero, Theme.Colors.White, cut)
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

-- A hand that taps `button` from over it until `trove` is cleaned: it lifts as the button that pulses grows, and is
-- still for who wants less motion. A child touches the hand and not what it shows: a touch on it presses the button.
function Finger.tap(button: Button.Handle, trove: Packages.Trove)
	local finger, lift = Finger.new(button.instance, TAPPING, trove, true)
	finger.Position = LOOK.OnTile
	if not CameraShot.isStill() then
		local stop = Motion.pulse(lift, nil, LOOK.Lift)
		trove:Add(function()
			stop()
		end)
	end
	local hand: TextButton = trove:Add(Instance.new("TextButton"))
	hand.Name = HAND_NAME
	hand.Text = ""
	hand.AutoButtonColor = false
	hand.BackgroundTransparency = 1
	-- A gamepad has the button itself.
	hand.Selectable = false
	hand.AnchorPoint = Vector2.new(0.5, 1)
	hand.Position = UDim2.fromScale(0.5, 0)
	hand.Size = UDim2.fromOffset(LOOK.Touch.X, LOOK.Touch.Y)
	hand.ZIndex = finger.ZIndex + 1
	Layers.wire(hand, trove, {
		activate = button.activate,
		hover = button.hover,
		press = button.press,
		release = button.release,
	})
	hand.Parent = button.instance
end

return Finger
