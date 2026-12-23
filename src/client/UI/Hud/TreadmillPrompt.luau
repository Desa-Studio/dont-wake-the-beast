--!strict
-- TreadmillPrompt: the Train and Stop button of the player's own treadmill (E14), centered over the
-- bottom of the HUD. It offers Train while the character stands on its own treadmill, within
-- Config/Treadmill.MountReach, with empty arms; Stop while the player trains, wherever they are;
-- and nothing otherwise. Train pulses to invite and the button pops in when it appears.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local OwnPlot = require(script.Parent.Parent.OwnPlot)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)

type ClientContext = ClientContext.ClientContext

-- What the prompt offers.
type Offer = "Train" | "Stop"

local NAME = "TreadmillPrompt"
local ICON = "Treadmill"
local STYLE: Theme.ButtonStyle = "Stud"
local BUTTON_SIZE = Theme.Sizes.Buttons[STYLE].Size
local PROGRESS = Theme.Progress
local TIMING = Theme.Motion
local THEMES: { [Offer]: string } = { Train = "green", Stop = "red" }
table.freeze(THEMES)

-- What the prompt shows and remembers between looks.
type View = {
	button: Button.Handle,
	pop: UIScale,
	popIn: Tween,
	pulse: UIScale,
	offer: Offer?,
	stopPulse: (() -> ())?,
}

local TreadmillPrompt = {}

-- Whether the local character stands within MountReach of the treadmill of its own plot.
function TreadmillPrompt.nearOwnTreadmill(ctx: ClientContext): boolean
	local layout, here = OwnPlot.layout(ctx), OwnPlot.standing(ctx)
	if layout == nil or here == nil then
		return false
	end
	local reach = 2 * Treadmill.MountReach
	local size = { x = layout.treadmillSize.x + reach, z = layout.treadmillSize.z + reach }
	return WorldLayout.inRectangle(here, layout.treadmill, size)
end

-- What the prompt offers now: Stop while training, Train on the own treadmill with empty arms.
local function offerOf(ctx: ClientContext): Offer?
	if ctx.ProgressControls.training() then
		return "Stop"
	end
	if #ctx.TripControls.cargo() == 0 and TreadmillPrompt.nearOwnTreadmill(ctx) then
		return "Train"
	end
	return nil
end

-- The root, centered over the bottom edge, which pulses, and the holder of the button, which pops in.
local function buildRoot(trove: Packages.Trove): (Frame, UIScale, Frame, UIScale)
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Size = UDim2.fromOffset(BUTTON_SIZE.X, BUTTON_SIZE.Y)
	root.Visible = false
	local pulse = Instance.new("UIScale")
	pulse.Name = "Pulse"
	pulse.Parent = root
	local holder = Layers.frame("Holder", root)
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = holder
	return root, pulse, holder, pop
end

-- The button of the prompt in `holder`, owned by `trove`; it calls `onPress`.
local function buildButton(holder: Frame, trove: Packages.Trove, onPress: () -> ()): Button.Handle
	local button = Button.new(holder, {
		text = "",
		theme = THEMES.Train,
		style = STYLE,
		icon = ICON,
		onActivated = onPress,
	})
	Layers.own(trove, button)
	button.instance.Name = "PromptButton"
	return button
end

-- Puts the prompt PromptBottom px over the bottom edge, centered; on a phone, lower and between the
-- cart button and Calm.
local function place(root: Frame, compact: boolean)
	local phone = Theme.Compact.Prompt
	root.Position = if compact
		then UDim2.new(0.5, -phone.Left, 1, -phone.Bottom)
		else UDim2.new(0.5, 0, 1, -PROGRESS.PromptBottom)
end

-- Shows `offer` on the prompt, or hides it; a prompt that appears pops in.
local function show(view: View, root: Frame, offer: Offer?)
	if offer == view.offer then
		return
	end
	local appears = view.offer == nil
	view.offer = offer
	root.Visible = offer ~= nil
	if offer then
		view.button.setText(offer)
		view.button.setTheme(THEMES[offer])
	end
	Pulse.toggle(view, view.pulse, offer == "Train")
	if offer and appears then
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	end
end

-- Lets the key of Capture train and stop too, and says so on the button: there is no beast to catch on
-- a treadmill. A beast in reach keeps the key, and so does an open panel.
local function followKey(view: View, ctx: ClientContext, trove: Packages.Trove)
	Layers.own(trove, KeyHint.new(view.button.instance, ctx, "Capture"))
	trove:Connect(ctx.Input.ActionBegan, function(action: ClientContext.GameAction)
		local isFree = ctx.PanelControls.current() == nil and not ctx.Carry.canCapture()
		if action == "Capture" and view.offer and isFree then
			view.button.activate()
		end
	end)
end

-- Calls `look` every CheckSeconds: where the character stands changes without an event.
local function followSteps(ctx: ClientContext, trove: Packages.Trove, look: () -> ())
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			debug.profilebegin(NAME)
			if clock() - lastLook >= PROGRESS.CheckSeconds then
				lastLook = clock()
				look()
			end
			debug.profileend()
		end)
	end
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function TreadmillPrompt.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root, pulse, holder, pop = buildRoot(trove)
	local progress = ctx.ProgressControls
	-- The button exists before the view that answers it; it calls through this.
	local onPress: () -> () = function() end
	local button = buildButton(holder, trove, function()
		onPress()
	end)
	local popIn: Tween = trove:Add(TweenService:Create(pop, TIMING.ToastIn, { Scale = 1 }))
	local view: View =
		{ button = button, pop = pop, popIn = popIn, pulse = pulse, offer = nil, stopPulse = nil }
	onPress = function()
		if view.offer == "Stop" then
			progress.dismount()
		elseif view.offer == "Train" then
			progress.mount()
		end
	end
	trove:Add(function()
		show(view, root, nil)
	end)
	local function look()
		show(view, root, offerOf(ctx))
	end
	followKey(view, ctx, trove)
	trove:Connect(progress.TrainingChanged, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.ClientState.changed("plot"), look)
	followSteps(ctx, trove, look)
	HudLayout.follow(parent, trove, function(compact: boolean)
		place(root, compact)
	end)
	look()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return TreadmillPrompt
