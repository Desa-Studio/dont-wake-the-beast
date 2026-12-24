--!strict
-- EnergyDrinkButton: the button that buys an Energy Drink, beside the counters or, on a phone, under them.
-- It shows near the player's own treadmill, but for a phone, and while they train, and while a drink runs its
-- caption shows anywhere. The caption says Energy Drink, or the time the drink has left, which pulses; the glossy button
-- below says the price at the player's treadmill level and greys out while they cannot pay it.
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
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Theme = require(script.Parent.Parent.Theme)
local ButtonKey = require(script.Parent.ButtonKey)
local ChatRoom = require(script.Parent.ChatRoom)
local HudLayout = require(script.Parent.HudLayout)
local Nearby = require(script.Parent.Nearby)

type ClientContext = ClientContext.ClientContext

local NAME = "EnergyDrinkButton"
local CAPTION = Copy.Hud.Drink
local ICON = "EnergyDrink"
local THEME = "cash"
local COUNTER = Theme.Hud.Counter
local PROGRESS = Theme.Progress
local DRINK = PROGRESS.Drink
-- How far under the counters its caption goes on a phone: the icon of the Speed leans out of its row.
local CLEAR = 2 * COUNTER.Gap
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
	root.Size = UDim2.fromOffset(DRINK.Button.X, DRINK.Caption + DRINK.Button.Y)
	root.Visible = false
	local caption = Label.new(root, { text = CAPTION, size = "body" })
	Layers.own(trove, caption)
	caption.instance.Name = "Caption"
	caption.instance.Size = UDim2.new(1, 0, 0, DRINK.Caption)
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
	view.caption.setText(if drinking then timeLeft(left) else CAPTION)
	Pulse.toggle(view, view.captionScale, drinking and view.root.Visible)
	local price = TreadmillRules.drinkPrice(progress.rebirths())
	view.button.setText(Format.thousands(price))
	view.button.setDisabled(ctx.EconomyControls.coins() < price)
end

-- Puts `root` at the right of both counters or, on a phone, under them.
local function place(root: Frame, compact: boolean)
	root.AnchorPoint = Vector2.new(if compact then 1 else 0, 0)
	root.Position = if compact
		then UDim2.new(1, -COUNTER.Margin, 0, COUNTER.Margin + 2 * COUNTER.Step + CLEAR)
		else UDim2.fromOffset(COUNTER.Margin + COUNTER.Size.X + COUNTER.Gap, COUNTER.Top)
end

-- Builds the screen under `parent`, the root of the HUD, and returns its handle.
function EnergyDrinkButton.build(parent: Instance, ctx: ClientContext): ClientContext.ScreenHandle
	local trove = Trove.new()
	local progress = ctx.ProgressControls
	local view = build(trove, function()
		progress.buyDrink()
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
	HudLayout.follow(parent, trove, function(compact: boolean)
		place(view.root, compact)
		look()
	end)
	ChatRoom.keepAside(view.root, parent, trove)
	return table.freeze({
		instance = view.root,
		destroy = function()
			trove:Destroy()
		end,
	})
end

return EnergyDrinkButton
