--!strict
-- EnergyDrinkButton: the button that buys an Energy Drink, beside the counters or, on a phone, whose corner is
-- full of them, beside Stop.
-- It shows near the player's own treadmill, but for a phone, and while they train, and while a drink runs its
-- caption shows anywhere. The caption says Energy Drink, or the time the drink has left, which pulses; the glossy button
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
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Theme = require(script.Parent.Parent.Theme)
local ButtonKey = require(script.Parent.ButtonKey)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local Nearby = require(script.Parent.Nearby)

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
	return { root = root, caption = caption, captionScale = captionScale, button = button }
end

-- Puts the caption of `view`, `wide` px, over the right end of the screen, of `size` px.
local function resize(view: View, size: Vector2, wide: number)
	view.root.Size = UDim2.fromOffset(size.X, size.Y)
	view.caption.instance.Size = UDim2.fromOffset(wide, DRINK.Caption)
end

-- Puts the screen at the right of both counters. On a phone it goes beside Stop while the player trains, and
-- the time left alone, no wider than it is, beside the bar of the rebirth or, with a beast in the arms, which
-- takes that bar away, in its place: the middle is then of what the game says.
local function place(view: View, compact: boolean, atTreadmill: boolean, carrying: boolean)
	local root, whole = view.root, Vector2.new(DRINK.Button.X, DRINK.Caption + DRINK.Button.Y)
	if not compact then
		root.AnchorPoint = Vector2.zero
		root.Position = UDim2.fromOffset(COUNTER.Margin + COUNTER.Size.X + COUNTER.Gap, COUNTER.Top)
		resize(view, whole, DRINK.Button.X)
	elseif atTreadmill then
		root.AnchorPoint = Vector2.one
		root.Position = UDim2.new(1, -COMPACT.Drink.Right, 1, -COMPACT.PromptBottom)
		resize(view, whole, COMPACT.Drink.Caption)
	else
		root.AnchorPoint = Vector2.new(1, 0)
		local right = if carrying then COUNTER.Margin else COMPACT.Drink.Away
		root.Position = UDim2.new(1, -right, 0, COUNTER.Margin + 2 * COUNTER.Step)
		resize(view, Vector2.new(COMPACT.Drink.Time, DRINK.Caption), COMPACT.Drink.Time)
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
local function refresh(view: View, ctx: ClientContext, now: number, compact: boolean)
	local progress = ctx.ProgressControls
	local drinkUntil = progress.drinkUntil()
	local left = if drinkUntil then drinkUntil - now else 0
	local drinking = left > 0
	-- A phone has no room for it beside Train: it waits for the training.
	local atTreadmill = progress.training() ~= nil
		or (not compact and Nearby.of(ctx) == "treadmill")
	view.root.Visible = drinking or atTreadmill
	view.button.instance.Visible = atTreadmill
	place(view, compact, atTreadmill, #ctx.TripControls.cargo() > 0)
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
		refresh(view, ctx, now, HudLayout.isCompact(parent))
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
