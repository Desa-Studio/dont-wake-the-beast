--!strict
-- RebirthPanel: the window of the next rebirth (E14): the treadmill of now and the one it gives
-- (RebirthStage), what goes and what stays (RebirthLists), and at the bottom a bar for the Speed and one
-- for the coins it asks, beside the button. A rebirth asks for a second press within ConfirmSeconds,
-- while a warning says every coin goes, bought ones too, and the button turns red. While something
-- stands in the way the button is gray, and a press says what; without it, it pulses to invite. After
-- the last rebirth the window says so and the button stays off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local ProgressBar = require(script.Parent.Parent.Primitives.ProgressBar)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelStates = require(script.Parent.PanelStates)
local PanelWindow = require(script.Parent.PanelWindow)
local RebirthLists = require(script.Parent.RebirthLists)
local RebirthStage = require(script.Parent.RebirthStage)

type ClientContext = ClientContext.ClientContext

local NAME = "RebirthPanel"
local PANEL: ClientContext.PanelName = "Rebirth"
local TEXTS = Copy.Panels.Rebirth
local PANELS = Theme.Panels
local REBIRTH = ThemeWindows.Rebirth
local NOTES = Theme.Colors.Notes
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

-- A bar of what a rebirth asks for, after its icon, which is a check once the player has it.
type Bar = { bar: ProgressBar.Handle, icon: Frame, check: Frame }

-- What the panel shows and what it remembers between events. `next` holds what only shows while a
-- rebirth is left, and `max` what shows after the last one.
type View = {
	setLoaded: (isLoaded: boolean) -> (),
	next: Frame,
	max: Frame,
	stage: RebirthStage.Handle,
	-- The two bars and what takes their place: what else stands in the way, or the warning.
	needs: Frame,
	speed: Bar,
	coins: Bar,
	note: Label.Handle,
	button: Button.Handle,
	buttonScale: UIScale,
	-- What a press answers while something stands in the way.
	blocked: string?,
	confirmUntil: number?,
	-- When the press that asked for the last rebirth came.
	askedAt: number?,
	-- How many rebirths the window showed last.
	shown: number?,
	stopPulse: (() -> ())?,
}

local RebirthPanel = {}

-- The icon `name` at the left of `row`.
local function buildIcon(row: Frame, name: string, trove: Packages.Trove): Frame
	local icon = Icon.new(row, { name = name, size = REBIRTH.BarIcon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.fromScale(0, 0.5)
	icon.instance.Rotation = Theme.Sizes.WindowIcon.Tilt
	return icon.instance
end

-- The bar `name` in `needs`, at its top or at its bottom (`side` 0 or 1), owned by `trove`.
local function buildBar(
	needs: Frame,
	props: { read name: string, read icon: string, read side: number },
	trove: Packages.Trove
): Bar
	local row = Layers.frame(props.name, needs)
	row.AnchorPoint = Vector2.new(0, props.side)
	row.Position = UDim2.fromScale(0, props.side)
	row.Size = UDim2.new(1, 0, 0, REBIRTH.Bar)
	local bar = ProgressBar.new(row, { tone = "calm" })
	Layers.own(trove, bar)
	local left = REBIRTH.BarIcon + REBIRTH.Gap
	bar.instance.Position = UDim2.fromOffset(left, 0)
	bar.instance.Size = UDim2.new(1, -left, 1, 0)
	return {
		bar = bar,
		icon = buildIcon(row, props.icon, trove),
		check = buildIcon(row, "Check", trove),
	}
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

-- What shows while a rebirth is left, over the bottom row: the two treadmills and the strip under them.
local function buildNext(
	next: Frame,
	ctx: ClientContext,
	trove: Packages.Trove
): RebirthStage.Handle
	local stage = Layers.frame("Stage", next)
	stage.Size = UDim2.new(1, 0, 1, -(REBIRTH.Strip + REBIRTH.Gap))
	local strip = Layers.frame("Strip", next)
	strip.AnchorPoint = Vector2.new(0, 1)
	strip.Position = UDim2.fromScale(0, 1)
	strip.Size = UDim2.new(1, 0, 0, REBIRTH.Strip)
	RebirthLists.build(strip, trove)
	return RebirthStage.new(stage, ctx, trove)
end

-- Builds every piece of the panel in `body`; the button calls `onPress`.
local function buildView(
	body: Frame,
	ctx: ClientContext,
	onPress: () -> (),
	trove: Packages.Trove
): View
	local content = Layers.frame("Content", body)
	content.Position = UDim2.fromOffset(REBIRTH.Padding, REBIRTH.Padding)
	content.Size = UDim2.new(1, -2 * REBIRTH.Padding, 1, -2 * REBIRTH.Padding)
	local over = UDim2.new(1, 0, 1, -(REBIRTH.Bottom + REBIRTH.Gap))
	local next = Layers.frame("Next", content)
	next.Size = over
	local note = string.format(TEXTS.MaxNote, #Rebirth.Steps)
	local maxProps = { name = "Max", icon = "Rebirth", text = TEXTS.MaxTitle, note = note }
	local max = PanelStates.poster(content, maxProps, trove)
	max.Size = over
	local bottom = Layers.frame("Bottom", content)
	bottom.AnchorPoint = Vector2.new(0, 1)
	bottom.Position = UDim2.fromScale(0, 1)
	bottom.Size = UDim2.new(1, 0, 0, REBIRTH.Bottom)
	local beside = UDim2.new(1, -(REBIRTH.Button.X + 2 * REBIRTH.Gap), 1, 0)
	local needs = Layers.frame("Needs", bottom)
	needs.Size = beside
	local blocked = Label.new(bottom, { text = "", size = "body", fill = NOTES.bad })
	Layers.own(trove, blocked)
	blocked.instance.Name = "Note"
	blocked.instance.Size = beside
	local buttonScale, button = buildButton(bottom, onPress, trove)
	return {
		setLoaded = PanelStates.waiting(body, content, REBIRTH.Waiting, trove),
		next = next,
		max = max,
		stage = buildNext(next, ctx, trove),
		needs = needs,
		speed = buildBar(needs, { name = "SpeedBar", icon = "Speed", side = 0 }, trove),
		coins = buildBar(needs, { name = "CoinsBar", icon = "Coin", side = 1 }, trove),
		note = blocked,
		button = button,
		buttonScale = buttonScale,
	}
end

-- What of `step` the player lacks with `speed` and `coins`, or nil when nothing.
local function lackOf(step: Rebirth.RebirthStep, speed: number, coins: number): string?
	local lacksSpeed, lacksCoins = speed < step.Speed, coins < step.Coins
	local needSpeed = if lacksSpeed then Format.shortUp(step.Speed - speed) else ""
	local needCoins = if lacksCoins then Format.shortUp(step.Coins - coins) else ""
	if lacksSpeed and lacksCoins then
		return string.format(TEXTS.NeedBoth, needSpeed, needCoins)
	elseif lacksSpeed then
		return string.format(TEXTS.NeedSpeed, needSpeed)
	elseif lacksCoins then
		return string.format(TEXTS.NeedCoins, needCoins)
	end
	return nil
end

-- What else keeps the player from a rebirth now, or nil when nothing does. The server checks it all
-- again.
local function busyOf(ctx: ClientContext): string?
	if #ctx.TripControls.cargo() > 0 then
		return TEXTS.Carrying
	end
	return if ctx.ProgressControls.training() then TEXTS.Training else nil
end

-- Writes the bar of a requirement: how much of `needed` the player has.
local function showBar(row: Bar, text: string, have: number, needed: number)
	row.bar.setValue(have / needed)
	row.bar.setText(string.format(text, Format.progress(have, needed)))
	row.check.Visible, row.icon.Visible = have >= needed, have < needed
end

-- Shows the treadmills of the player, who did `rebirths`, once the window is open: nobody looks at their
-- meshes before.
local function showStage(
	view: View,
	ctx: ClientContext,
	rebirths: number,
	step: Rebirth.RebirthStep
)
	if ctx.PanelControls.current() ~= PANEL or not ctx.ProgressControls.isLoaded() then
		return
	end
	view.stage.update(rebirths, step.Cart)
	if view.shown and rebirths > view.shown then
		view.stage.celebrate()
	end
	view.shown = rebirths
end

-- Writes the panel as `ctx` has the player.
local function refresh(view: View, ctx: ClientContext)
	local progress, serverTime = ctx.ProgressControls, ctx.deps.serverTime
	local speed = progress.speedAt(if serverTime then serverTime() else 0)
	local coins, rebirths = ctx.EconomyControls.coins(), progress.rebirths()
	local step = RebirthRules.next(rebirths)
	view.setLoaded(progress.isLoaded())
	view.next.Visible, view.max.Visible = step ~= nil, step == nil
	local state, note = "max", nil :: string?
	view.blocked = nil
	if step then
		local lack = lackOf(step, speed, coins)
		-- While the bars say what is missing, nothing else has to.
		note = if lack then nil else busyOf(ctx)
		view.blocked = lack or note
		state = if progress.isWaiting("Rebirth")
			then "waiting"
			elseif view.blocked then "blocked"
			elseif view.confirmUntil then "confirm"
			else "ready"
		showBar(view.speed, TEXTS.Speed, speed, step.Speed)
		showBar(view.coins, TEXTS.Coins, coins, step.Coins)
		showStage(view, ctx, rebirths, step)
	end
	if state == "confirm" then
		note = TEXTS.Warning
	end
	view.note.instance.Visible = note ~= nil
	view.note.setText(note or "")
	view.needs.Visible = step ~= nil and note == nil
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
		view.stage.shake()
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

-- What writes the panel, and what forgets its confirmation.
type Actions = { read update: () -> (), read endConfirm: () -> () }

-- Writes the panel on each change of what it shows, and forgets the confirmation when it closes.
local function follow(view: View, ctx: ClientContext, actions: Actions, trove: Packages.Trove)
	local update = actions.update
	PanelMoves.enter(view.stage.faces, ctx, PANEL, trove)
	-- A confirmation does not wait behind a closed panel: whoever opens it again reads the warning.
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == PANEL then
			update()
		elseif view.confirmUntil then
			actions.endConfirm()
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
	trove:Connect(progress.Refused, function()
		if view.askedAt and ctx.PanelControls.current() == PANEL then
			view.stage.shake()
		end
	end)
	trove:Connect(ctx.EconomyControls.CoinsChanged, update)
	trove:Connect(ctx.TripControls.CargoChanged, update)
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
	view = buildView(window.body, ctx, function()
		press(view, ctx, confirming, endConfirm)
	end, trove)
	follow(view, ctx, { update = update, endConfirm = endConfirm }, trove)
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
