--!strict
-- CaptureGesture: how the Capture button says without a word that it is held (spec 012, BF): a finger comes down on
-- it, the bar over it fills while the finger stays, and it all starts again. It shows to who the tutorial asks for
-- their first beast, until they catch it, and to who only tapped it, until they do. The press of the player takes it
-- away: the bar is theirs then. A beast of a closed biome is not to be held. Who wants less motion sees the finger
-- down and still.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Theme = require(script.Parent.Parent.Theme)
local CaptureLock = require(script.Parent.CaptureLock)

type ClientContext = ClientContext.ClientContext

local NAME = "HoldFinger"
local LOOK = Theme.Guide.Finger
local CYCLE = LOOK.Down + LOOK.Hold + LOOK.Up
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

-- What it draws on: the button, and what writes the bar over it, from 0, when it does not show, to 1.
export type Parts = { read button: GuiObject, read fill: (value: number) -> () }

-- What it remembers: whether the player pressed or fills the bar now, whether they caught a beast, whether the last
-- press was too short, how many they carry, and since when it shows.
type State = {
	isPressed: boolean,
	isFilling: boolean,
	knows: boolean,
	tapped: boolean,
	carried: number,
	since: number?,
}

export type Handle = {
	-- The bar of the player is at `value`.
	read progress: (value: number) -> (),
	-- Their press was too short.
	read tap: () -> (),
}

local CaptureGesture = {}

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

-- The hand, white with a dark edge as the stickers, and the scale that lifts it: it stands on the tip of its finger.
local function build(button: GuiObject, trove: Packages.Trove): (Frame, UIScale)
	local finger: Frame = trove:Add(Layers.frame(NAME, nil))
	finger.AnchorPoint = LOOK.Tip
	finger.Size = UDim2.fromOffset(LOOK.Size.X, LOOK.Size.Y)
	finger.ZIndex = Layers.Z.Sticker + 1
	finger.Visible = false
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

-- How far the finger is lifted, from 0, on the button, to 1, and how full the bar is, `seconds` after it began.
local function poseAt(seconds: number): (number, number)
	local at = seconds % CYCLE
	if at < LOOK.Down then
		return 1 - at / LOOK.Down, 0
	elseif at < LOOK.Down + LOOK.Hold then
		return 0, (at - LOOK.Down) / (LOOK.Hold - LOOK.Full)
	end
	return (at - LOOK.Down - LOOK.Hold) / LOOK.Up, 0
end

local function isWanted(state: State, ctx: ClientContext): boolean
	local step = ctx.TutorialView.view()
	local isNew = step ~= nil and step.goal == "capture" and not state.knows
	return not state.isPressed
		and not state.isFilling
		and (isNew or state.tapped)
		and ctx.Carry.canCapture()
		and CaptureLock.biomeInReach(ctx) == nil
end

-- Has `look` follow what changes whether it shows.
local function follow(state: State, ctx: ClientContext, trove: Packages.Trove, look: () -> ())
	-- The device says the press: the capture itself starts a moment later, once the server answers.
	local function onPress(isPressed: boolean): (action: ClientContext.GameAction) -> ()
		return function(action: ClientContext.GameAction)
			if action == "Capture" then
				state.isPressed = isPressed
				look()
			end
		end
	end
	trove:Connect(ctx.Input.ActionBegan, onPress(true))
	trove:Connect(ctx.Input.ActionEnded, onPress(false))
	trove:Connect(ctx.TutorialView.Changed, look)
	trove:Connect(ctx.Carry.CapturableChanged, look)
	trove:Connect(ctx.BiomeControls.Changed, look)
	trove:Connect(ctx.TripControls.CargoChanged, function()
		local carried = #ctx.TripControls.cargo()
		if carried > state.carried then
			state.knows, state.tapped = true, false
		end
		state.carried = carried
		look()
	end)
end

-- What it remembers of a player nothing is known of.
local function fresh(ctx: ClientContext): State
	return {
		isPressed = false,
		isFilling = false,
		knows = false,
		tapped = false,
		carried = #ctx.TripControls.cargo(),
		since = nil,
	}
end

-- Calls `draw` with each frame of `ctx`.
local function followFrames(ctx: ClientContext, trove: Packages.Trove, draw: () -> ())
	local frame = ctx.deps.frame
	if frame then
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			draw()
			debug.profileend()
		end)
	end
end

-- Keeps `finger` on what the player presses: the button or, on a device with one, its key.
local function followDevice(finger: Frame, ctx: ClientContext, trove: Packages.Trove)
	local function place()
		finger.Position = if ctx.Input.device() == "Touch" then LOOK.OnButton else LOOK.OnKey
	end
	trove:Connect(ctx.Input.DeviceChanged, place)
	place()
end

-- Puts the finger on `parts`, owned by `trove`, and returns its handle.
function CaptureGesture.new(parts: Parts, ctx: ClientContext, trove: Packages.Trove): Handle
	local finger, lift = build(parts.button, trove)
	local clock = ctx.deps.clock or os.clock
	local state = fresh(ctx)
	local function draw()
		if state.since == nil then
			return
		end
		local up, full = 0, LOOK.Still
		if not CameraShot.isStill() then
			up, full = poseAt(clock() - state.since)
		end
		lift.Scale = 1 + up * LOOK.Lift
		parts.fill(math.min(full, 1))
	end
	local function look()
		local isOn = isWanted(state, ctx)
		if isOn == (state.since ~= nil) then
			return
		end
		finger.Visible = isOn
		if isOn then
			state.since = clock()
			draw()
		else
			state.since = nil
			if not state.isFilling then
				parts.fill(0)
			end
		end
	end
	follow(state, ctx, trove, look)
	followDevice(finger, ctx, trove)
	followFrames(ctx, trove, draw)
	look()
	return table.freeze({
		progress = function(value: number)
			state.isFilling = value > 0
			look()
		end,
		tap = function()
			state.tapped = true
			look()
		end,
	})
end

return CaptureGesture
