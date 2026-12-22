--!strict
-- RebirthPanel: the panel of the next rebirth (E14): a bar for the Speed and one for the coins it
-- asks, the reward, what the player loses and what they keep, and the button. A rebirth asks for a
-- second press within ConfirmSeconds, while a warning says every coin goes, bought ones too, and
-- the button turns red. The button is off until both requirements are met, and then it pulses to
-- invite. After the last rebirth the panel says so and the button stays off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Theme = require(script.Parent.Parent.Theme)
local PanelWindow = require(script.Parent.PanelWindow)
local RebirthLists = require(script.Parent.RebirthLists)

type ClientContext = ClientContext.ClientContext

local NAME = "RebirthPanel"
local TITLE = "Rebirth"
local PANEL: ClientContext.PanelName = "Rebirth"
local BUTTON_TEXT = "Rebirth"
local CONFIRM_BUTTON_TEXT = "Confirm"
local CONFIRM_TEXT = "Sure? All your coins will be gone, bought ones too."
local MAX_TEXT = "Max rebirths reached!"
local CART_TEXT = "+ Cart"
local THEMES = table.freeze({ ready = "orange", confirm = "red", max = "gray" })
local PANELS = Theme.Panels
local REBIRTH = Theme.Progress.Rebirth
-- The height of the button with the room for its pulse.
local HOLDER = REBIRTH.Button.Y + PANELS.Gap

-- What the panel shows and what it remembers between events.
type View = {
	speed: ProgressBar.Handle,
	coins: ProgressBar.Handle,
	level: RebirthLists.Reward,
	cart: Frame,
	max: Label.Handle,
	warning: Label.Handle,
	button: Button.Handle,
	buttonScale: UIScale,
	confirmUntil: number?,
	stopPulse: (() -> ())?,
}

local RebirthPanel = {}

-- The column at the left of `body`, for the button, and the list over it, for the requirements,
-- the reward and the warning. The list scrolls: a phone is not tall enough for all of it, and the
-- button must be there whatever the list holds.
local function buildColumn(body: Frame): (Frame, ScrollingFrame)
	local column = Layers.frame("Requirements", body)
	column.Position = UDim2.fromOffset(PANELS.Padding, PANELS.Padding)
	column.Size = UDim2.new(REBIRTH.Split, -2 * PANELS.Padding, 1, -2 * PANELS.Padding)
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, PANELS.Gap)
	local steps = PanelWindow.scroller(column, "Steps", list, PANELS.Gap / 2)
	steps.Size = UDim2.new(1, 0, 1, -(HOLDER + PANELS.Gap))
	return column, steps
end

-- A bar in `list` at `order`, owned by `trove`.
local function bar(
	list: ScrollingFrame,
	trove: Packages.Trove,
	name: string,
	order: number
): ProgressBar.Handle
	local handle = ProgressBar.new(list, { tone = "calm" })
	Layers.own(trove, handle)
	handle.instance.Name = name
	handle.instance.LayoutOrder = order
	handle.instance.Size = UDim2.new(1, 0, 0, REBIRTH.Bar)
	return handle
end

-- A label in `list` at `order`, owned by `trove`.
local function line(
	list: ScrollingFrame,
	trove: Packages.Trove,
	size: Label.Size,
	order: number
): Label.Handle
	local handle = Label.new(list, { text = "", size = size })
	Layers.own(trove, handle)
	handle.instance.LayoutOrder = order
	return handle
end

-- The holder of the button at the bottom of `column`, which pulses as one, and the button, which
-- calls `onPress`.
local function buildButton(
	column: Frame,
	trove: Packages.Trove,
	onPress: () -> ()
): (UIScale, Button.Handle)
	local holder = Layers.frame("ButtonHolder", column)
	holder.AnchorPoint = Vector2.new(0, 1)
	holder.Position = UDim2.fromScale(0, 1)
	holder.Size = UDim2.new(1, 0, 0, HOLDER)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button = Button.new(holder, {
		text = BUTTON_TEXT,
		theme = THEMES.ready,
		style = "Chunky",
		icon = "Rebirth",
		onActivated = onPress,
	})
	Layers.own(trove, button)
	button.instance.Name = "RebirthButton"
	button.instance.AnchorPoint = Vector2.new(0.5, 0.5)
	button.instance.Position = UDim2.fromScale(0.5, 0.5)
	button.instance.Size = UDim2.fromOffset(REBIRTH.Button.X, REBIRTH.Button.Y)
	return scale, button
end

-- Builds every piece of the panel in `body`; the button calls `onPress`.
local function buildView(body: Frame, trove: Packages.Trove, onPress: () -> ()): View
	local column, steps = buildColumn(body)
	local speed = bar(steps, trove, "SpeedBar", 1)
	local coins = bar(steps, trove, "CoinsBar", 2)
	local level = RebirthLists.reward(steps, trove, "Treadmill", 3)
	local cart = RebirthLists.reward(steps, trove, "Cart", 4)
	cart.setText(CART_TEXT)
	local max = line(steps, trove, "title", 5)
	max.setText(MAX_TEXT)
	local warning = line(steps, trove, "body", 6)
	warning.setText(CONFIRM_TEXT)
	local buttonScale, button = buildButton(column, trove, onPress)
	RebirthLists.build(body, trove)
	return {
		speed = speed,
		coins = coins,
		level = level,
		cart = cart.instance,
		max = max,
		warning = warning,
		button = button,
		buttonScale = buttonScale,
		confirmUntil = nil,
		stopPulse = nil,
	}
end

-- Writes the panel for `speed`, `coins` and the rebirths done.
local function refresh(view: View, speed: number, coins: number, rebirths: number)
	local step = RebirthRules.next(rebirths)
	view.speed.instance.Visible = step ~= nil
	view.coins.instance.Visible = step ~= nil
	view.max.instance.Visible = step == nil
	-- The button is off until both requirements are met, so the warning about every coin only
	-- shows for a rebirth that can happen; the server still checks them.
	local ready = step ~= nil and speed >= step.Speed and coins >= step.Coins
	local confirming = ready and view.confirmUntil ~= nil
	view.warning.instance.Visible = confirming
	-- The warning takes the place of the reward: on a phone it would be under the end of the list.
	view.level.instance.Visible = step ~= nil and not confirming
	view.cart.Visible = step ~= nil and step.Cart and not confirming
	view.button.setDisabled(not ready)
	view.button.setText(if confirming then CONFIRM_BUTTON_TEXT else BUTTON_TEXT)
	view.button.setTheme(
		if step == nil then THEMES.max elseif confirming then THEMES.confirm else THEMES.ready
	)
	if step == nil then
		Pulse.toggle(view, view.buttonScale, false)
		return
	end
	view.speed.setValue(speed / step.Speed)
	view.speed.setText(`Speed {Format.thousands(speed)} / {Format.thousands(step.Speed)}`)
	view.coins.setValue(coins / step.Coins)
	view.coins.setText(`Coins {Format.thousands(coins)} / {Format.thousands(step.Coins)}`)
	view.level.setText(`Treadmill level {rebirths + 1}`)
	Pulse.toggle(view, view.buttonScale, ready)
end

-- Answers a press of the button: the first asks for confirmation for ConfirmSeconds, following
-- the frames of `ctx` in `confirming` to let it run out; a second one before then asks for the
-- rebirth, unless it comes so soon that it is a double tap. `endConfirm` forgets the confirmation and `update` writes the panel again.
local function press(
	view: View,
	ctx: ClientContext,
	confirming: Packages.Trove,
	answers: { read endConfirm: () -> (), read update: () -> () }
)
	local clock = ctx.deps.clock or os.clock
	local now = clock()
	local answer = PanelWindow.answer(now, view.confirmUntil)
	if answer == "ignore" then
		return
	elseif answer == "confirm" then
		answers.endConfirm()
		ctx.ProgressControls.rebirth()
		return
	end
	view.confirmUntil = now + PANELS.ConfirmSeconds
	local frame = ctx.deps.frame
	if frame then
		confirming:Connect(frame, function()
			if view.confirmUntil and clock() >= view.confirmUntil then
				answers.endConfirm()
			end
		end)
	end
	answers.update()
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function RebirthPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TITLE, header = "gold", icon = "Rebirth", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	local progress, economy = ctx.ProgressControls, ctx.EconomyControls
	local serverTime = ctx.deps.serverTime
	-- The frames the panel follows while a confirmation waits, to let it run out.
	local confirming = trove:Extend()
	local view: View
	local function update()
		local now = if serverTime then serverTime() else 0
		refresh(view, progress.speedAt(now), economy.coins(), progress.rebirths())
	end
	local function endConfirm()
		view.confirmUntil = nil
		confirming:Clean()
		update()
	end
	view = buildView(window.body, trove, function()
		press(view, ctx, confirming, { endConfirm = endConfirm, update = update })
	end)
	-- A confirmation does not wait behind a closed panel: whoever opens it again reads the warning.
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current ~= PANEL and view.confirmUntil then
			endConfirm()
		end
	end)
	trove:Add(function()
		Pulse.toggle(view, view.buttonScale, false)
	end)
	trove:Connect(progress.SpeedChanged, update)
	trove:Connect(progress.TrainingChanged, update)
	trove:Connect(progress.RebirthsChanged, update)
	trove:Connect(economy.CoinsChanged, update)
	update()
	root.Parent = parent
	return table.freeze({
		instance = root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return RebirthPanel
