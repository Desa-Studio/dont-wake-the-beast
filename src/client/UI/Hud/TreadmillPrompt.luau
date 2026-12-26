--!strict
-- TreadmillPrompt: the Train and Stop button of the player's own treadmill (E14), centered over the
-- bottom of the HUD. It offers Train while the character stands on its own treadmill or beside
-- it (Hud/Nearby), with empty arms; Stop while the player trains, wherever they are;
-- and nothing otherwise. Train pulses to invite, and Stop once the tutorial has no more training to ask for: after
-- it, Go get it! of TrainingGoal calls. The button pops in when it appears.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local KeyHint = require(script.Parent.Parent.Primitives.KeyHint)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Theme = require(script.Parent.Parent.Theme)
local HudLayout = require(script.Parent.HudLayout)
local Nearby = require(script.Parent.Nearby)
local OffTreadmill = require(script.Parent.OffTreadmill)
local ThirdSeat = require(script.Parent.ThirdSeat)
local Trained = require(script.Parent.Trained)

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

-- What the prompt offers now: Stop while training, Train on the own treadmill with empty arms.
local function offerOf(ctx: ClientContext): Offer?
	if ctx.ProgressControls.training() then
		return "Stop"
	end
	if #ctx.TripControls.cargo() == 0 and Nearby.of(ctx) == "treadmill" then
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

-- Puts the prompt at the bottom center, close to the edge: the character is right over it.
local function place(root: Frame, compact: boolean)
	local bottom = if compact then Theme.Compact.PromptBottom else PROGRESS.PromptBottom
	root.Position = UDim2.new(0.5, 0, 1, -bottom)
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
	if offer and appears then
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
	end
end

-- Has the prompt offer `offer`, which calls for a press while `calls`, and take the seat it goes in.
local function put(view: View, root: Frame, offer: Offer?, calls: boolean)
	show(view, root, offer)
	Pulse.toggle(view, view.pulse, calls, Pulse.Turns.Treadmill)
	ThirdSeat.offer(NAME, offer ~= nil)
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

-- Whether `offer` is what the player should press: to train, but not beside a goal that is done elsewhere, and to stop
-- once the tutorial asks for no more Speed or something calls elsewhere.
local function isCalling(ctx: ClientContext, offer: Offer?): boolean
	local isLeaving = OffTreadmill.calls(ctx)
	if offer ~= "Train" then
		return offer == "Stop" and (Trained.isDone(ctx) or isLeaving)
	end
	local goals = ctx.GoalControls
	local view = goals.view()
	return view == nil or (view.goal.Place == "Treadmill" and not goals.wantsAnother())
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
		put(view, root, nil, false)
	end)
	local function look()
		local offer = offerOf(ctx)
		put(view, root, offer, isCalling(ctx, offer))
	end
	followKey(view, ctx, trove)
	trove:Connect(progress.TrainingChanged, look)
	trove:Connect(ctx.TutorialView.Changed, look)
	trove:Connect(ctx.GoalControls.Changed, look)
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
