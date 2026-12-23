--!strict
-- UpgradeRow: one upgrade in its panel: its icon, its name with the level, what it gives now and with
-- the next level, and the button that buys it, with the price beside the coin. Without the coins the
-- price turns red, says how many are missing and still answers a press; at the top level the row says
-- what it gives, and an upgrade of the cart shows a lock and the rebirth that gives the cart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Button = require(script.Parent.Parent.Primitives.Button)
local Icon = require(script.Parent.Parent.Primitives.Icon)
local Label = require(script.Parent.Parent.Primitives.Label)
local Layers = require(script.Parent.Parent.Primitives.Layers)
local Toast = require(script.Parent.Parent.Primitives.Toast)
local Theme = require(script.Parent.Parent.Theme)

type UpgradeName = Economy.UpgradeName

local COLORS = Theme.Colors
local SIZES = Theme.Sizes
local PANELS = Theme.Panels
local ROW = PANELS.Row
local BODY, SMALL = SIZES.Text.body.Height, SIZES.Text.small.Height
local TEXTS = Copy.Panels.Upgrades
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
local LOOKS: { [string]: { read theme: string, read icon: string } } = {
	buy = { theme = "cash", icon = "Coin" },
	no_coins = { theme = "red", icon = "Coin" },
	max_level = { theme = "gray", icon = "Check" },
	needs_cart = { theme = "gray", icon = "Lock" },
}
for _, look in LOOKS do
	table.freeze(look)
end
table.freeze(LOOKS)

-- What the row shows: the level and the coins of the player, whether they have a cart, and whether the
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
	read clock: () -> number,
	read onBuy: () -> (),
}

-- What changes in a row.
type Parts = {
	level: Label.Handle,
	effect: Label.Handle,
	buy: Button.Handle,
	note: Label.Handle,
}

local UpgradeRow = {}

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

-- What upgrade `name` gives at `level` and with the next one: "10 → 15 pen spaces".
local function effectOf(name: UpgradeName, level: number): string
	local amount = amountOf(name, level)
	if level < CONFIGS[name].MaxLevel then
		amount = string.format(TEXTS.Change, amount, amountOf(name, level + 1))
	end
	return string.format(TEXTS.Effects[name].Text, amount)
end

-- A label of `size` in `row`, owned by `trove`.
local function label(row: Frame, size: Label.Size, align: Label.Align, trove: Packages.Trove)
	local handle = Label.new(row, { text = "", size = size, align = align })
	Layers.own(trove, handle)
	handle.instance.ZIndex = Layers.Z.Text
	return handle
end

-- The icon, the name with the level at its right, and under them what the upgrade gives; returns the
-- last two.
local function buildInfo(
	row: Frame,
	name: UpgradeName,
	trove: Packages.Trove
): (Label.Handle, Label.Handle)
	local icon = Icon.new(row, { name = ICONS[name], size = ROW.Icon })
	Layers.own(trove, icon)
	icon.instance.AnchorPoint = Vector2.new(0, 0.5)
	icon.instance.Position = UDim2.new(0, PANELS.Gap, 0.5, 0)
	icon.instance.Rotation = SIZES.WindowIcon.Tilt
	icon.instance.ZIndex = Layers.Z.Text
	local left, right = 2 * PANELS.Gap + ROW.Icon, ROW.Button.X + 3 * PANELS.Gap
	local top = (ROW.Height - BODY - SMALL) / 2
	local title = label(row, "body", "left", trove)
	title.setText(CONFIGS[name].DisplayName)
	title.instance.Position = UDim2.fromOffset(left, top)
	title.instance.Size = UDim2.new(1, -(left + right + ROW.Level), 0, BODY)
	local level = label(row, "small", "right", trove)
	level.instance.AnchorPoint = Vector2.new(1, 0)
	level.instance.Position = UDim2.new(1, -right, 0, top + (BODY - SMALL) / 2)
	level.instance.Size = UDim2.fromOffset(ROW.Level, SMALL)
	local effect = label(row, "small", "left", trove)
	effect.setFill(COLORS.Notes.good)
	effect.instance.Position = UDim2.fromOffset(left, top + BODY)
	effect.instance.Size = UDim2.new(1, -(left + right), 0, SMALL)
	return level, effect
end

-- The button at the right of `row` and the note under it.
local function buildBuy(
	row: Frame,
	onPress: () -> (),
	trove: Packages.Trove
): (Button.Handle, Label.Handle)
	local buy =
		Button.new(row, { text = "", theme = "cash", style = "Glossy", onActivated = onPress })
	Layers.own(trove, buy)
	buy.instance.Name = "BuyButton"
	buy.instance.AnchorPoint = Vector2.new(1, 0.5)
	buy.instance.Size = UDim2.fromOffset(ROW.Button.X, ROW.Button.Y)
	buy.instance.ZIndex = Layers.Z.Text
	local note = label(row, "small", "center", trove)
	note.instance.Name = "Note"
	note.instance.AnchorPoint = Vector2.new(1, 1)
	note.instance.Position = UDim2.new(1, -PANELS.Gap, 1, -PANELS.Gap / 4)
	note.instance.Size = UDim2.fromOffset(ROW.Button.X, ROW.Note)
	return buy, note
end

-- Writes `parts` for the player's `status`; returns the coins that are missing, 0 when none is.
local function update(parts: Parts, name: UpgradeName, status: Status): number
	local level = status.level
	local canBuy, reason = UpgradeRules.canBuy({
		name = name,
		level = level,
		coins = status.coins,
		hasCart = status.hasCart,
	})
	local price = UpgradeRules.price(name, level) or 0
	local missing = if reason == "no_coins" then price - status.coins else 0
	parts.level.setText(string.format(TEXTS.Level, level, CONFIGS[name].MaxLevel))
	parts.effect.setText(effectOf(name, level))
	local note = ""
	if reason == "no_coins" then
		note = string.format(Copy.Panels.Missing, Format.shortUp(missing))
	elseif reason == "needs_cart" then
		note = string.format(TEXTS.CartFrom, firstCart())
	end
	parts.note.instance.Visible = note ~= ""
	parts.note.setText(note)
	parts.note.setFill(if reason == "no_coins" then COLORS.Notes.bad else nil)
	-- The button makes room for its note.
	local lift = if note == "" then 0 else ROW.Note / 2
	local buy, look = parts.buy, LOOKS[reason or "buy"]
	buy.instance.Position = UDim2.new(1, -PANELS.Gap, 0.5, -lift)
	buy.setTheme(look.theme)
	buy.setIcon(look.icon)
	buy.setText(
		if reason == "max_level"
			then TEXTS.Max
			elseif reason == "needs_cart" then TEXTS.NeedsCart
			else Format.short(price)
	)
	buy.setWaiting(status.isWaiting)
	buy.setDisabled(not (canBuy or reason == "no_coins"))
	return missing
end

-- Builds the row in `list`, owned by `trove`, and returns the function that writes it.
function UpgradeRow.new(list: Instance, props: Props, trove: Packages.Trove): (status: Status) -> ()
	local row = Layers.frame(`{props.name}Row`, nil)
	row.LayoutOrder = props.order
	row.Size = UDim2.new(1, 0, 0, ROW.Height)
	row.BackgroundTransparency = SIZES.Slot.Fade
	row.BackgroundColor3 = COLORS.Slot
	Layers.corner(row, SIZES.Window.Corner)
	Layers.stroke(row, COLORS.SlotStroke, SIZES.Outline)
	Layers.studs(row, true)
	Layers.line(row, SIZES.Outline, COLORS.SlotLine, SIZES.Slot.LineFade)
	local missing, pressedAt = 0, -math.huge
	local level, effect = buildInfo(row, props.name, trove)
	local buy, note = buildBuy(row, function()
		-- The second tap of a double one, once the server answered the first, would buy two levels or say
		-- that the coins just spent are missing.
		local now = props.clock()
		if now - pressedAt < PANELS.DoubleTapSeconds then
			return
		elseif missing > 0 then
			local text = string.format(Copy.Panels.MissingCoins, Format.shortUp(missing))
			Toast.show(text, "bad")
			return
		end
		pressedAt = now
		props.onBuy()
	end, trove)
	local parts: Parts = { level = level, effect = effect, buy = buy, note = note }
	row.Parent = list
	return function(status: Status)
		missing = update(parts, props.name, status)
	end
end

return UpgradeRow
