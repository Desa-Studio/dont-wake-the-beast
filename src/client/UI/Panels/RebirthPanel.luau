--!strict
-- RebirthPanel: the panel of the next rebirth (E14): a bar for the Speed and one for the coins it
-- asks, what the player loses and what they keep (RebirthLists), and at the bottom the reward, what
-- still stands in the way and the button. A rebirth asks for a second press within ConfirmSeconds,
-- while a warning says every coin goes, bought ones too, and the button turns red. While something
-- stands in the way the button is gray, and a press says what; without it, it pulses to invite. After
-- the last rebirth the panel says so and the button stays off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local HudLayout = require(script.Parent.Parent.Hud.HudLayout)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local RebirthLists = require(script.Parent.RebirthLists)

type ClientContext = ClientContext.ClientContext

local NAME = "RebirthPanel"
local PANEL: ClientContext.PanelName = "Rebirth"
local TEXTS = Copy.Panels.Rebirth
local PANELS = Theme.Panels
local REBIRTH = Theme.Progress.Rebirth
local NOTES = Theme.Colors.Notes
local SMALL = Theme.Sizes.Text.small.Height
-- How the button is.
local LOOKS: { [string]: { read text: string, read theme: string, read icon: string? } } = {
	ready = { text = TEXTS.Button, theme = "orange", icon = "Rebirth" },
	blocked = { text = TEXTS.Button, theme = "gray", icon = "Lock" },
	confirm = { text = TEXTS.Confirm, theme = "red", icon = "Rebirth" },
	waiting = { text = TEXTS.Waiting, theme = "gray", icon = nil },
	max = { text = TEXTS.Max, theme = "gray", icon = "Check" },
}
for _, look in LOOKS do
	table.freeze(look)
end
table.freeze(LOOKS)

-- What the panel shows and what it remembers between events. `next` holds what only shows while a
-- rebirth is left, and `max` what shows after the last one.
type View = {
	setLoaded: (isLoaded: boolean) -> (),
	next: Frame,
	max: Frame,
	bars: { speed: ProgressBar.Handle, coins: ProgressBar.Handle },
	offer: Frame,
	level: RebirthLists.Reward,
	cart: RebirthLists.Reward,
	note: Label.Handle,
	warning: Label.Handle,
	button: Button.Handle,
	buttonScale: UIScale,
	-- What a press answers while something stands in the way.
	blocked: string?,
	confirmUntil: number?,
	-- When the press that asked for the last rebirth came.
	askedAt: number?,
	stopPulse: (() -> ())?,
}

local RebirthPanel = {}

-- A bar in `parent`, in the column `column` of two, owned by `trove`.
local function buildBar(
	parent: Frame,
	name: string,
	column: number,
	trove: Packages.Trove
): ProgressBar.Handle
	local bar = ProgressBar.new(parent, { tone = "calm" })
	Layers.own(trove, bar)
	bar.instance.Name = name
	bar.instance.Position = UDim2.new((column - 1) / 2, (column - 1) * PANELS.Gap / 2, 0, 0)
	bar.instance.Size = UDim2.new(0.5, -PANELS.Gap / 2, 0, REBIRTH.Bar)
	return bar
end

-- The button at the right of `bottom`, which pulses with its holder and calls `onPress`.
local function buildButton(
	bottom: Frame,
	onPress: () -> (),
	trove: Packages.Trove
): (UIScale, Button.Handle)
	local holder = Layers.frame("ButtonHolder", bottom)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(1, -REBIRTH.Button.X / 2, 0.5, 0)
	holder.Size = UDim2.fromOffset(REBIRTH.Button.X, REBIRTH.Button.Y)
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local button =
		Button.new(holder, { text = "", theme = "orange", style = "Chunky", onActivated = onPress })
	Layers.own(trove, button)
	button.instance.Name = "RebirthButton"
	button.instance.Size = UDim2.fromScale(1, 1)
	return scale, button
end

-- The reward over what is missing in `offer`, at the left of the button.
local function buildOffer(
	offer: Frame,
	trove: Packages.Trove
): (RebirthLists.Reward, RebirthLists.Reward, Label.Handle)
	local rewards = REBIRTH.Bottom - SMALL
	local level = RebirthLists.reward(offer, "Treadmill", trove)
	level.instance.Size = UDim2.new(REBIRTH.Treadmill, 0, 0, rewards)
	local cart = RebirthLists.reward(offer, "Cart", trove)
	cart.instance.Position = UDim2.fromScale(REBIRTH.Treadmill, 0)
	cart.instance.Size = UDim2.new(1 - REBIRTH.Treadmill, 0, 0, rewards)
	cart.setText(TEXTS.Cart)
	local note = Label.new(offer, { text = "", size = "small", align = "left" })
	Layers.own(trove, note)
	note.instance.Name = "Note"
	note.instance.Position = UDim2.fromOffset(PANELS.Gap / 2, rewards)
	note.instance.Size = UDim2.new(1, -PANELS.Gap / 2, 0, SMALL)
	return level, cart, note
end

-- Builds every piece of the panel in `body`, placed for a phone while `layer` is one; the button calls
-- `onPress`.
local function buildView(
	body: Frame,
	layer: Instance,
	onPress: () -> (),
	trove: Packages.Trove
): View
	local content = Layers.frame("Content", body)
	content.Position = UDim2.fromOffset(PANELS.Padding, PANELS.Padding)
	content.Size = UDim2.new(1, -2 * PANELS.Padding, 1, -2 * PANELS.Padding)
	local over = UDim2.new(1, 0, 1, -(REBIRTH.Bottom + PANELS.Gap))
	local next = Layers.frame("Next", content)
	next.Size = over
	local lists = Layers.frame("Lists", next)
	lists.Position = UDim2.fromOffset(0, REBIRTH.Bar + PANELS.Gap)
	lists.Size = UDim2.new(1, 0, 1, -(REBIRTH.Bar + PANELS.Gap))
	HudLayout.follow(layer, trove, RebirthLists.build(lists, trove))
	local note = string.format(TEXTS.MaxNote, #Rebirth.Steps)
	local maxProps = { name = "Max", icon = "Rebirth", text = TEXTS.MaxTitle, note = note }
	local max = PanelStates.poster(content, maxProps, trove)
	max.Size = over
	local bottom = Layers.frame("Bottom", content)
	bottom.AnchorPoint = Vector2.new(0, 1)
	bottom.Position = UDim2.fromScale(0, 1)
	bottom.Size = UDim2.new(1, 0, 0, REBIRTH.Bottom)
	local beside = UDim2.new(1, -(REBIRTH.Button.X + 2 * PANELS.Gap), 1, 0)
	local offer = Layers.frame("Offer", bottom)
	offer.Size = beside
	local level, cart, missing = buildOffer(offer, trove)
	local warning = Label.new(bottom, { text = TEXTS.Warning, size = "body" })
	Layers.own(trove, warning)
	warning.setFill(NOTES.bad)
	warning.instance.Size = beside
	local buttonScale, button = buildButton(bottom, onPress, trove)
	return {
		setLoaded = PanelStates.waiting(body, content, PANELS.Waiting.Rebirth, trove),
		next = next,
		max = max,
		bars = {
			speed = buildBar(next, "SpeedBar", 1, trove),
			coins = buildBar(next, "CoinsBar", 2, trove),
		},
		offer = offer,
		level = level,
		cart = cart,
		note = missing,
		warning = warning,
		button = button,
		buttonScale = buttonScale,
	}
end

-- What keeps the player from doing the rebirth `step` with `speed` and `coins`, or nil when nothing
-- does. The server checks it all again.
local function blockOf(
	ctx: ClientContext,
	step: Rebirth.RebirthStep,
	speed: number,
	coins: number
): string?
	local lacksSpeed, lacksCoins = speed < step.Speed, coins < step.Coins
	local needSpeed = if lacksSpeed then Format.shortUp(step.Speed - speed) else ""
	local needCoins = if lacksCoins then Format.shortUp(step.Coins - coins) else ""
	if lacksSpeed and lacksCoins then
		return string.format(TEXTS.NeedBoth, needSpeed, needCoins)
	elseif lacksSpeed then
		return string.format(TEXTS.NeedSpeed, needSpeed)
	elseif lacksCoins then
		return string.format(TEXTS.NeedCoins, needCoins)
	elseif #ctx.TripControls.cargo() > 0 then
		return TEXTS.Carrying
	end
	return if ctx.ProgressControls.training() then TEXTS.Training else nil
end

-- Writes the bar of a requirement: how much of `needed` the player has.
local function showBar(bar: ProgressBar.Handle, text: string, have: number, needed: number)
	bar.setValue(have / needed)
	bar.setText(string.format(text, Format.progress(have, needed)))
end

-- Writes the panel as `ctx` has the player.
local function refresh(view: View, ctx: ClientContext)
	local progress, serverTime = ctx.ProgressControls, ctx.deps.serverTime
	local speed = progress.speedAt(if serverTime then serverTime() else 0)
	local coins, rebirths = ctx.EconomyControls.coins(), progress.rebirths()
	local step = RebirthRules.next(rebirths)
	view.setLoaded(progress.isLoaded())
	view.next.Visible, view.max.Visible = step ~= nil, step == nil
	local state = "max"
	view.blocked = nil
	if step then
		view.blocked = blockOf(ctx, step, speed, coins)
		state = if progress.isWaiting("Rebirth")
			then "waiting"
			elseif view.blocked then "blocked"
			elseif view.confirmUntil then "confirm"
			else "ready"
		showBar(view.bars.speed, TEXTS.Speed, speed, step.Speed)
		showBar(view.bars.coins, TEXTS.Coins, coins, step.Coins)
		view.level.setText(string.format(TEXTS.Treadmill, rebirths + 1))
		view.cart.instance.Visible = step.Cart
		view.note.setText(view.blocked or TEXTS.Ready)
		view.note.setFill(if view.blocked then NOTES.bad else NOTES.good)
	end
	-- The warning takes the place of the reward, beside the button that asks for the second press.
	view.warning.instance.Visible = state == "confirm"
	view.offer.Visible = step ~= nil and state ~= "confirm"
	local look = LOOKS[state]
	view.button.setText(look.text)
	view.button.setTheme(look.theme)
	view.button.setIcon(look.icon)
	view.button.setWaiting(state == "waiting")
	view.button.setDisabled(state == "max")
	Pulse.toggle(view, view.buttonScale, state == "ready" or state == "confirm")
end

-- Answers a press of the button: what stands in the way, if anything does; if not, the first asks for
-- confirmation for ConfirmSeconds, following the frames of `ctx` in `confirming` to let it run out,
-- and a second one before then asks for the rebirth, unless it comes so soon that it is a double tap.
-- `endConfirm` forgets the confirmation.
local function press(
	view: View,
	ctx: ClientContext,
	confirming: Packages.Trove,
	endConfirm: () -> ()
)
	local clock = ctx.deps.clock or os.clock
	local now = clock()
	if view.askedAt and now - view.askedAt < PANELS.DoubleTapSeconds then
		return
	elseif view.blocked then
		Toast.show(view.blocked, "bad")
		return
	end
	local answer = PanelWindow.answer(now, view.confirmUntil)
	if answer == "ignore" then
		return
	elseif answer == "confirm" then
		view.askedAt = now
		endConfirm()
		ctx.ProgressControls.rebirth()
		return
	end
	confirming:Clean()
	view.confirmUntil = now + PANELS.ConfirmSeconds
	local frame = ctx.deps.frame
	if frame then
		confirming:Connect(frame, function()
			debug.profilebegin(NAME)
			if view.confirmUntil and clock() >= view.confirmUntil then
				endConfirm()
			end
			debug.profileend()
		end)
	end
	refresh(view, ctx)
end

-- Builds the screen under `parent`, the root of the panel layer, and returns its handle.
function RebirthPanel.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	local windowProps: PanelWindow.Props =
		{ title = TEXTS.Title, header = "gold", icon = "Rebirth", panel = PANEL }
	local window = PanelWindow.new(root, ctx, windowProps, trove)
	-- The frames the panel follows while a confirmation waits, to let it run out.
	local confirming = trove:Extend()
	local view: View
	local function update()
		refresh(view, ctx)
	end
	local function endConfirm()
		view.confirmUntil = nil
		confirming:Clean()
		update()
	end
	view = buildView(window.body, parent, function()
		press(view, ctx, confirming, endConfirm)
	end, trove)
	-- A confirmation does not wait behind a closed panel: whoever opens it again reads the warning.
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current ~= PANEL and view.confirmUntil then
			endConfirm()
		end
	end)
	trove:Add(function()
		Pulse.toggle(view, view.buttonScale, false)
	end)
	local progress = ctx.ProgressControls
	trove:Connect(progress.SpeedChanged, update)
	trove:Connect(progress.TrainingChanged, update)
	trove:Connect(progress.RebirthsChanged, update)
	trove:Connect(progress.WaitingChanged, update)
	trove:Connect(ctx.EconomyControls.CoinsChanged, update)
	trove:Connect(ctx.TripControls.CargoChanged, update)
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
