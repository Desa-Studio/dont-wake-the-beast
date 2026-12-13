--!strict
-- TreadmillPrompt: the Train and Stop button of the player's own treadmill (E14), centered over the
-- bottom of the HUD. It offers Train while the character stands on its own treadmill, within
-- Config/Treadmill.MountReach, with empty arms; Stop while the player trains, wherever they are;
-- and nothing otherwise. Train pulses to invite and the button pops in when it appears.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)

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
	local plot = ctx.ClientState.get("plot")
	if type(plot) ~= "number" or plot % 1 ~= 0 or plot < 1 or plot > WorldConfig.PlotCount then
		return false
	end
	local ownPosition = ctx.deps.ownPosition
	local position = if ownPosition then ownPosition() else nil
	if position == nil then
		return false
	end
	local layout = WorldLayout.plot(plot)
	local reach = 2 * Treadmill.MountReach
	local size = { x = layout.treadmillSize.x + reach, z = layout.treadmillSize.z + reach }
	return WorldLayout.inRectangle({ x = position.X, z = position.Z }, layout.treadmill, size)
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

-- The root, centered PromptBottom px over the bottom edge, which pulses, and the holder of the
-- button, which pops in.
local function buildRoot(trove: Packages.Trove): (Frame, UIScale, Frame, UIScale)
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.AnchorPoint = Vector2.new(0.5, 1)
	root.Position = UDim2.new(0.5, 0, 1, -PROGRESS.PromptBottom)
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
	local pulses = offer == "Train"
	if pulses and view.stopPulse == nil then
		view.stopPulse = Motion.pulse(view.pulse)
	elseif not pulses and view.stopPulse then
		local stop = view.stopPulse
		view.stopPulse = nil
		stop()
	end
	if offer and appears then
		view.pop.Scale = TIMING.Toast.InScale
		view.popIn:Play()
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
	trove:Connect(progress.TrainingChanged, look)
	trove:Connect(ctx.TripControls.CargoChanged, look)
	trove:Connect(ctx.ClientState.changed("plot"), look)
	local clock, frame = ctx.deps.clock, ctx.deps.frame
	if clock and frame then
		local lastLook = clock()
		trove:Connect(frame, function()
			if clock() - lastLook >= PROGRESS.CheckSeconds then
				lastLook = clock()
				look()
			end
		end)
	end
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
