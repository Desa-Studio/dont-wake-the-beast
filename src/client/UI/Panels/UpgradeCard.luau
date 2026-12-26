--!strict
-- UpgradeCard: one upgrade in its window, in a color of its own: its name, a pip per level, its icon,
-- what it gives now and with the next level, and the button that buys it. Without the coins the button
-- says how many are missing; at the top level it says so, and an upgrade of the cart wears a padlock
-- until the player has one. Every button but that of the top level answers a press. A level bought is
-- celebrated, and a refusal shakes the card.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Pulse = require(script.Parent.Parent.Motion.Pulse)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local CollectionGem = require(script.Parent.CollectionGem)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)

type UpgradeName = Economy.UpgradeName

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local CARD = ThemeWindows.Upgrade
local BODY, SMALL = SIZES.Text.body.Height, SIZES.Text.small.Height
local CENTER = Vector2.new(0.5, 0.5)
local INNER = UDim2.new(1, -2 * CARD.Padding, 0, 0)
local TEXTS = Copy.Panels.Upgrades
local GROW = Theme.Motion.WindowSlide
-- Reason: Config/Upgrades is a record of the six upgrades; read here by their names.
local CONFIGS = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }
-- The icon of each upgrade: the Calm Kit shares the Calm's, the cart upgrades the cart's.
local ICONS: { [UpgradeName]: string } = {
	Pen = "Paw",
	Feeder = "Feeder",
	CalmKit = "Calm",
	SoftGrip = "SoftGrip",
	Cage = "Cart",
	Suspension = "Cart",
}
table.freeze(ICONS)
-- What the player has of an upgrade at a level, where it is more than what its levels add.
local TOTALS: { [UpgradeName]: (level: number) -> number } = {
	Pen = UpgradeRules.penCapacity,
	CalmKit = UpgradeRules.calmCharges,
}
table.freeze(TOTALS)
-- How the button is while the player can buy, lacks the coins, is at the top level or lacks a cart.
local LOOKS: { [string]: { read theme: string, read icon: string? } } = {
	buy = { theme = "cash", icon = "Coin" },
	no_coins = { theme = "red", icon = nil },
	max_level = { theme = "gray", icon = "Check" },
	needs_cart = { theme = "gray", icon = nil },
}
for _, look in LOOKS do
	table.freeze(look)
end
table.freeze(LOOKS)

-- What the card shows: the level and the coins of the player, whether they have a cart, and whether the
-- next level is bought and waits for the server.
export type Status = {
	read level: number,
	read coins: number,
	read hasCart: boolean,
	read isWaiting: boolean,
}

export type Props = {
	read name: UpgradeName,
	read order: number,
	-- The turn of its button for the focus, if it is not that of its place.
	read focus: number?,
	-- Whether it comes among cards that are there already, and makes itself room.
	read grows: boolean?,
	read clock: () -> number,
	read onBuy: () -> (),
}

export type Handle = {
	read update: (status: Status) -> (),
	-- Shakes the card: its purchase was refused.
	read shake: () -> (),
	-- Has its button pulse, for a window with something else to press.
	read call: (on: boolean) -> (),
}

-- What changes in a card.
type Parts = {
	pips: { Frame },
	lock: Frame,
	amount: Label.Handle,
	buy: Button.Handle,
}

local UpgradeCard = {}

-- The first rebirth that gives a cart.
local function firstCart(): number
	for index, step in Rebirth.Steps do
		if step.Cart then
			return index
		end
	end
	return #Rebirth.Steps
end

-- What upgrade `name` gives at `level`, as the player reads it: "15", "+20%".
local function amountOf(name: UpgradeName, level: number): string
	local total = TOTALS[name]
	local amount = if total then total(level) else UpgradeRules.effect(name, level)
	-- A step under 1 is a share.
	local shown = if CONFIGS[name].Step < 1 then amount * 100 else amount
	return string.format(TEXTS.Effects[name].Value, math.round(shown))
end

-- What upgrade `name` gives at `level` and with the next one: "10 → 15".
local function changeOf(name: UpgradeName, level: number): string
	local amount = amountOf(name, level)
	return if level < CONFIGS[name].MaxLevel
		then string.format(TEXTS.Change, amount, amountOf(name, level + 1))
		else amount
end

-- A pip per level of upgrade `name`, in a row under its name.
local function buildPips(face: Frame, name: UpgradeName): { Frame }
	local pips, count = {}, CONFIGS[name].MaxLevel
	local step = CARD.Pip.X + CARD.PipGap
	for index = 1, count do
		local pip = Layers.frame(`Pip{index}`, face)
		pip.AnchorPoint = CENTER
		pip.Position = UDim2.new(
			0.5,
			(index - (count + 1) / 2) * step,
			0,
			CARD.Padding + CARD.Title + CARD.Pip.Y / 2
		)
		pip.Size = UDim2.fromOffset(CARD.Pip.X, CARD.Pip.Y)
		pip.ZIndex = Layers.Z.Text
		pip.BackgroundTransparency = CARD.PipFade
		pip.BackgroundColor3 = CARD.PipOff
		Layers.corner(pip, CARD.PipCorner)
		Layers.stroke(pip, COLORS.StrokeDark, SIZES.Outline)
		local on = Layers.frame("On", pip)
		Layers.corner(on, CARD.PipCorner)
		Layers.paint(on, CARD.PipOn)
		pips[index] = on
	end
	return pips
end

-- The icon of the upgrade over turning rays, as large as the card leaves, and the padlock over it.
local function buildPicture(face: Frame, name: UpgradeName, trove: Packages.Trove): (Frame, Frame)
	local top = CARD.Padding + CARD.Title + CARD.Pip.Y + CARD.Padding / 2
	local bottom = CARD.Button + CARD.Pill + 2.5 * CARD.Padding
	local area = Layers.frame("Picture", face)
	area.AnchorPoint = CENTER
	area.Position = UDim2.new(0.5, 0, 0.5, (top - bottom) / 2)
	area.Size = UDim2.new(1, 0, 1, -(top + bottom))
	area.ZIndex = Layers.Z.Line
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = area
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(CARD.IconMax, CARD.IconMax)
	limit.Parent = area
	CollectionGem.rays(
		area,
		{ color = COLORS.White, share = CARD.Rays, fade = CARD.RaysFade },
		trove
	)
	local icon = Icon.new(area, { name = ICONS[name], size = CARD.Icon })
	Layers.own(trove, icon)
	icon.instance.Size = UDim2.fromScale(1, 1)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Icon
	local lock = Icon.new(area, { name = "Lock", size = CARD.Lock })
	Layers.own(trove, lock)
	lock.instance.Name = "Padlock"
	lock.instance.AnchorPoint = CENTER
	lock.instance.Position = UDim2.fromScale(0.85, 0.8)
	lock.instance.ZIndex = Layers.Z.Sticker
	return area, lock.instance
end

-- The pill over the button: what the upgrade gives, over what that is.
local function buildEffect(face: Frame, name: UpgradeName, trove: Packages.Trove): Label.Handle
	local pill = PanelCards.pill(face, "Effect")
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 1, -(CARD.Button + 2 * CARD.Padding))
	pill.Size = INNER + UDim2.fromOffset(0, CARD.Pill)
	local amount = Label.new(pill, { text = "", size = "body", fill = COLORS.Notes.good })
	Layers.own(trove, amount)
	amount.instance.Name = "Amount"
	amount.instance.Position = UDim2.fromOffset(0, (CARD.Pill - BODY - SMALL) / 2)
	local what = Label.new(pill, { text = TEXTS.Effects[name].Text, size = "small" })
	Layers.own(trove, what)
	what.instance.Position = UDim2.fromOffset(CARD.Padding / 2, (CARD.Pill + BODY - SMALL) / 2)
	what.instance.Size = UDim2.new(1, -CARD.Padding, 0, SMALL)
	return amount
end

-- The button that buys the next level, in a holder that pulses.
local function buildBuy(
	face: Frame,
	onPress: () -> (),
	trove: Packages.Trove
): (Button.Handle, UIScale)
	local holder = Layers.frame("BuyHolder", face)
	holder.AnchorPoint = CENTER
	holder.Position = UDim2.new(0.5, 0, 1, -(CARD.Padding + CARD.Button / 2))
	holder.Size = INNER + UDim2.fromOffset(0, CARD.Button)
	holder.ZIndex = Layers.Z.Text
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local buy =
		Button.new(holder, { text = "", theme = "cash", style = "Glossy", onActivated = onPress })
	Layers.own(trove, buy)
	buy.instance.Name = "BuyButton"
	buy.instance.Size = UDim2.fromScale(1, 1)
	return buy, scale
end

-- Writes `parts` for the player's `status`; returns whether a press buys and, when it does not and the
-- button does not say why, what to answer.
local function update(parts: Parts, name: UpgradeName, status: Status): (boolean, string?)
	local level = status.level
	local canBuy, reason = UpgradeRules.canBuy({
		name = name,
		level = level,
		coins = status.coins,
		hasCart = status.hasCart,
	})
	for index, pip in parts.pips do
		pip.Visible = index <= level
	end
	parts.lock.Visible = reason == "needs_cart"
	parts.amount.setText(changeOf(name, level))
	local price = UpgradeRules.price(name, level) or 0
	local text, answer = Format.short(price), nil :: string?
	if reason == "max_level" then
		text = TEXTS.Max
	elseif reason == "needs_cart" then
		text, answer = TEXTS.NeedsCart, string.format(TEXTS.CartFrom, firstCart())
	elseif not canBuy then
		text = string.format(Copy.Panels.Missing, Format.shortUp(price - status.coins))
	end
	local buy, look = parts.buy, LOOKS[reason or "buy"]
	buy.setText(text)
	buy.setTheme(look.theme)
	buy.setIcon(look.icon)
	buy.setWaiting(status.isWaiting)
	buy.setDisabled(reason == "max_level")
	return canBuy, answer
end

-- Returns what has `scale` pulse, or stops it, until `trove` is cleaned.
local function caller(scale: UIScale, trove: Packages.Trove): (on: boolean) -> ()
	local pulse: Pulse.Holder = {}
	local function call(on: boolean)
		Pulse.toggle(pulse, scale, on, Pulse.Turns.Window)
	end
	trove:Add(function()
		call(false)
	end)
	return call
end

-- Gives `place` its turn on the shelf. One that comes among others makes itself room, but at once for who asked Roblox for
-- less motion.
local function put(place: Frame, props: Props, trove: Packages.Trove)
	trove:Add(place)
	place.LayoutOrder = props.order
	if not props.grows or CameraShot.isStill() then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Name = "Grow"
	scale.Scale = 0
	scale.Parent = place
	trove:Add(TweenService:Create(scale, GROW, { Scale = 1 })):Play()
end

-- Builds the card in `shelf`, owned by `trove`, and returns its handle.
function UpgradeCard.new(shelf: Instance, props: Props, trove: Packages.Trove): Handle
	local name = props.name
	local size = UDim2.new(0, CARD.Width, 1, 0)
	local card = PanelCards.new(shelf, `{name}Card`, size, CARD.Faces[name])
	put(card.place, props, trove)
	local face = card.face
	local title = Label.new(face, { text = CONFIGS[name].DisplayName, size = "body" })
	Layers.own(trove, title)
	title.instance.Position = UDim2.fromOffset(0, CARD.Padding / 2)
	title.instance.Size = UDim2.new(1, 0, 0, CARD.Title)
	title.instance.ZIndex = Layers.Z.Text
	local pips = buildPips(face, name)
	local picture, lock = buildPicture(face, name, trove)
	local canBuy, answer, pressedAt, shown = false, nil :: string?, -math.huge, nil :: number?
	local shake = PanelMoves.shaker(face, trove)
	local buy, calling = buildBuy(face, function()
		-- The second tap of a double one, once the server answered the first, would buy two levels or say
		-- that the coins just spent are missing.
		local now = props.clock()
		if now - pressedAt < Theme.Panels.DoubleTapSeconds then
			return
		elseif not canBuy then
			shake()
			if answer then
				Toast.show(answer, "bad")
			end
			return
		end
		pressedAt = now
		props.onBuy()
	end, trove)
	-- The cards come in one by one, and the focus goes to the first, wherever each is by then.
	buy.instance.SelectionOrder = props.focus or props.order
	local amount = buildEffect(face, name, trove)
	local parts: Parts = { pips = pips, lock = lock, amount = amount, buy = buy }
	local celebrate = PanelMoves.celebration(face, { picture }, trove)
	return table.freeze({
		shake = shake,
		call = caller(calling, trove),
		update = function(status: Status)
			canBuy, answer = update(parts, name, status)
			if shown and status.level > shown then
				celebrate()
			end
			shown = status.level
		end,
	})
end

return UpgradeCard
