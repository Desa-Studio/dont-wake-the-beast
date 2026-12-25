--!strict
-- EnergyDrinkButton: the button that buys an Energy Drink, beside the counters or, on a phone, whose corner is
-- full of them, beside Stop.
-- It shows near the player's own treadmill, but for a phone, and while they train, and while a drink runs its
-- caption shows anywhere, beside a picture of it. The caption says Energy Drink, or the time the drink has left, which pulses; the glossy button
-- below says the price at the player's treadmill level; it is grey while they cannot pay it, and then a press says
-- how many coins are missing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Theme = require(script.Parent.Parent.Theme)
local ButtonKey = require(script.Parent.ButtonKey)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local Nearby = require(script.Parent.Nearby)
local PhoneCorner = require(script.Parent.PhoneCorner)

type ClientContext = ClientContext.ClientContext

local NAME = "EnergyDrinkButton"
local CAPTION = Copy.Hud.Drink
local CAPTION_SHORT = Copy.Hud.DrinkShort
local ICON = "EnergyDrink"
local THEME, OFF_THEME = "cash", "gray"
local COUNTER = Theme.Hud.Counter
local PROGRESS = Theme.Progress
local DRINK = PROGRESS.Drink
local COMPACT = Theme.Compact
local SECONDS_PER_MINUTE = 60

-- What the screen changes after it is built.
type View = {
	root: Frame,
	picture: Frame,
	caption: Label.Handle,
	captionScale: UIScale,
	button: Button.Handle,
	stopPulse: (() -> ())?,
}

local EnergyDrinkButton = {}

-- The time a drink has left, as the player reads it: minutes and seconds, "2:05".
local function timeLeft(seconds: number): string
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // SECONDS_PER_MINUTE, whole % SECONDS_PER_MINUTE)
end

-- The root, the caption and the button that buys, owned by `trove`.
local function build(trove: Packages.Trove, onBuy: () -> ()): View
	local root: Frame = trove:Add(Layers.frame(NAME, nil))
	root.Visible = false
	local caption = Label.new(root, { text = CAPTION, size = "body" })
	Layers.own(trove, caption)
	caption.instance.Name = "Caption"
	caption.instance.AnchorPoint = Vector2.new(1, 0)
	caption.instance.Position = UDim2.fromScale(1, 0)
	local picture = Icon.new(root, { name = ICON, size = DRINK.Icon })
	Layers.own(trove, picture)
	picture.instance.Name = "DrinkIcon"
	local captionScale = Instance.new("UIScale")
	captionScale.Parent = caption.instance
	local button = Button.new(
		root,
		{ text = "", theme = THEME, style = "Glossy", icon = ICON, onActivated = onBuy }
	)
	Layers.own(trove, button)
	button.instance.Name = "DrinkButton"
	button.instance.Position = UDim2.fromOffset(0, DRINK.Caption)
	button.instance.Size = UDim2.fromOffset(DRINK.Button.X, DRINK.Button.Y)
	return {
		root = root,
		picture = picture.instance,
		caption = caption,
		captionScale = captionScale,
		button = button,
	}
end

-- Puts the caption of `view`, `wide` px, over the button, at its right end.
local function overButton(view: View, wide: number)
	view.root.Size = UDim2.fromOffset(DRINK.Button.X, DRINK.Caption + DRINK.Button.Y)
	view.caption.instance.AnchorPoint = Vector2.new(1, 0)
	view.caption.instance.Position = UDim2.fromScale(1, 0)
	view.caption.instance.Size = UDim2.fromOffset(wide, DRINK.Caption)
end

-- Puts the time left of `view` alone with its picture, which is on the side of the edge of the screen, as in the
-- counters: the right one on a phone.
local function besidePicture(view: View, compact: boolean)
	local time, side = COMPACT.Drink.Time, if compact then 1 else 0
	local icon = if compact then COMPACT.Drink.Icon else DRINK.Icon
	-- As tall as the bar of the rebirth, which is beside it on a phone.
	local tall = if compact then Theme.Hud.Meter.Size.Y else DRINK.Caption
	view.root.Size = UDim2.fromOffset(time + DRINK.Gap + icon, tall)
	view.picture.Size = UDim2.fromOffset(icon, icon)
	view.picture.AnchorPoint = Vector2.new(side, 0.5)
	view.picture.Position = UDim2.fromScale(side, 0.5)
	view.caption.instance.AnchorPoint = Vector2.new(1 - side, 0)
	view.caption.instance.Position = UDim2.fromScale(1 - side, 0)
	view.caption.instance.Size = UDim2.fromOffset(time, tall)
end

-- Puts the screen at the right of both counters. On a phone it goes beside Stop while the player trains, and
-- the time left with its picture, no wider than they are, beside the bar of the rebirth or, where it does not show,
-- in its place: the middle is of what the game says.
local function place(view: View, compact: boolean, atTreadmill: boolean, hasMeter: boolean)
	local root = view.root
	view.picture.Visible = not atTreadmill
	if atTreadmill then
		overButton(view, if compact then COMPACT.Drink.Caption else DRINK.Button.X)
	else
		besidePicture(view, compact)
	end
	if not compact then
		root.AnchorPoint = Vector2.zero
		root.Position = UDim2.fromOffset(COUNTER.Margin + COUNTER.Size.X + COUNTER.Gap, COUNTER.Top)
	elseif atTreadmill then
		root.AnchorPoint = Vector2.one
		root.Position = UDim2.new(1, -COMPACT.Drink.Right, 1, -COMPACT.PromptBottom)
	else
		root.AnchorPoint = Vector2.new(1, 0)
		local right = if hasMeter then COMPACT.Drink.Away else COUNTER.Margin
		-- Alone, no lower than the bar was: under it goes the clock of the night.
		local top = COUNTER.Margin + 2 * COUNTER.Step + (if hasMeter then COMPACT.Drink.Drop else 0)
		root.Position = UDim2.new(1, -right, 0, top)
	end
end

-- How many coins the player lacks for a drink; 0 or less when they have enough.
local function missing(ctx: ClientContext): number
	local price = TreadmillRules.drinkPrice(ctx.ProgressControls.rebirths())
	return price - ctx.EconomyControls.coins()
end

-- Asks for a drink, or says what it lacks: once, for the coins that come in meanwhile would make it another text,
-- and each would wait for its turn.
local function buy(ctx: ClientContext)
	local coins = missing(ctx)
	if coins <= 0 then
		ctx.ProgressControls.buyDrink()
	elseif not Toast.isShowing() then
		Toast.show(string.format(Copy.Hud.DrinkPoor, Format.priceUp(coins)), "bad")
	end
end

-- Writes the screen for the progress, the balance and where the character stands at `now`.
local function refresh(view: View, ctx: ClientContext, now: number, layer: Instance)
	local compact = HudLayout.isCompact(layer)
	local progress = ctx.ProgressControls
	local drinkUntil = progress.drinkUntil()
	local left = if drinkUntil then drinkUntil - now else 0
	local drinking = left > 0
	-- A phone has no room for it beside Train: it waits for the training.
	local atTreadmill = progress.training() ~= nil
		or (not compact and Nearby.of(ctx) == "treadmill")
	view.root.Visible = drinking or atTreadmill
	view.button.instance.Visible = atTreadmill
	place(view, compact, atTreadmill, PhoneCorner.hasMeter(ctx, layer))
	local name = if compact then CAPTION_SHORT else CAPTION
	view.caption.setText(if drinking then timeLeft(left) else name)
	Pulse.toggle(view, view.captionScale, drinking and view.root.Visible)
	local price = TreadmillRules.drinkPrice(progress.rebirths())
	view.button.setText(Format.thousands(price))
	view.button.setTheme(if missing(ctx) > 0 then OFF_THEME else THEME)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function EnergyDrinkButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local progress = ctx.ProgressControls
	local view = build(trove, function()
		buy(ctx)
	end)
	-- On its lower corner: over the upper one it covers the caption.
	local outset = Theme.Guide.Key.Outset
	local key = ButtonKey.bind(view.button, "Drink", ctx, trove)
	key.AnchorPoint = Vector2.new(0, 1)
	key.Position = UDim2.new(0, -outset, 1, outset)
	trove:Add(function()
		Pulse.toggle(view, view.captionScale, false)
	end)
	local serverTime = ctx.deps.serverTime
	local function look()
		local now = if serverTime then serverTime() else 0
		refresh(view, ctx, now, parent)
	end
	trove:Connect(progress.DrinkChanged, look)
	trove:Connect(progress.TrainingChanged, look)
	trove:Connect(progress.RebirthsChanged, look)
	trove:Connect(ctx.EconomyControls.CoinsChanged, look)
	trove:Connect(ctx.ClientState.changed("plot"), look)
	-- Where the character stands and the time left change without an event: looked at again
	-- every CheckSeconds; the caption changes once a second.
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
	HudLayout.follow(parent, trove, look)
	ChatRoom.keepAside(view.root, parent, trove)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return EnergyDrinkButton
