--!strict
-- PenRoom: more room for a full pen, on the shelf where its player would have to sell (spec 012, BK): the card of the Pen
-- upgrade, the same as in its own window, which one press buys. It goes first and calls while they have the coins, and
-- after the beasts, with what is missing, while they do not. At the top level there is none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local UpgradeCard = require(script.Parent.UpgradeCard)

type ClientContext = ClientContext.ClientContext

local NAME = "Pen"
local WAIT = `buy:{NAME}`
-- Before every beast, and after them, before the X of the window for the focus.
local FIRST, LAST = -1, Theme.Sizes.WindowClose.Order - 1
-- The window opens on its own, before who is still walking and jumping: a press this soon was not for it.
local SETTLE_SECONDS = 0.5

local PenRoom = {}

-- Whether the player has the coins for more room.
function PenRoom.canBuy(ctx: ClientContext): boolean
	local economy = ctx.EconomyControls
	local price = UpgradeRules.price(NAME, economy.upgrades().Pen)
	return economy.isLoaded("upgrades") and price ~= nil and economy.coins() >= price
end

-- Returns what buys the room, for a press that comes once the window `panel` settled, and what says whether the player asked
-- for it since then: told once.
local function buyer(
	ctx: ClientContext,
	panel: ClientContext.PanelName,
	trove: Packages.Trove
): (() -> (), () -> boolean)
	local clock = ctx.deps.clock or os.clock
	local openedAt, asked = -math.huge, false
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == panel then
			openedAt, asked = clock(), false
		end
	end)
	return function()
		if clock() - openedAt >= SETTLE_SECONDS then
			asked = true
			ctx.EconomyControls.buy(NAME)
		end
	end, function(): boolean
		local before = asked
		asked = false
		return before
	end
end

-- Writes `card`, which goes first or not, as `ctx` has the player.
local function write(card: UpgradeCard.Handle, ctx: ClientContext, isFirst: boolean)
	local economy = ctx.EconomyControls
	local isWaiting = economy.isWaiting(WAIT)
	card.update({
		level = economy.upgrades().Pen,
		coins = economy.coins(),
		hasCart = ctx.CartControls.view() ~= nil,
		isWaiting = isWaiting,
	})
	card.call(isFirst and not isWaiting)
end

-- Keeps the card in `shelf`, of the window `panel`, until `trove` is cleaned. `changed` is called when the player gets the
-- coins for it, or no longer has them.
function PenRoom.follow(
	shelf: ScrollingFrame,
	ctx: ClientContext,
	panel: ClientContext.PanelName,
	changed: () -> (),
	trove: Packages.Trove
)
	local economy, visit = ctx.EconomyControls, trove:Extend()
	local card: UpgradeCard.Handle?, shownFirst = nil, nil :: boolean?
	local buy, wasAsked = buyer(ctx, panel, trove)
	-- Its place, and that of the focus, are given to a card as it is made.
	local function build(isFirst: boolean): UpgradeCard.Handle
		return UpgradeCard.new(shelf, {
			name = NAME,
			order = if isFirst then FIRST else LAST,
			clock = ctx.deps.clock or os.clock,
			onBuy = buy,
		}, visit)
	end
	local function look()
		local hasNext = UpgradeRules.price(NAME, economy.upgrades().Pen) ~= nil
		local isOffered = hasNext and economy.isLoaded("upgrades")
		local isFirst: boolean? = if isOffered then PenRoom.canBuy(ctx) else nil
		if isFirst ~= shownFirst then
			shownFirst = isFirst
			visit:Clean()
			card = if isFirst == nil then nil else build(isFirst)
			changed()
		end
		if card then
			write(card, ctx, isFirst == true)
		end
	end
	trove:Connect(economy.UpgradesChanged, look)
	trove:Connect(economy.CoinsChanged, look)
	trove:Connect(economy.WaitingChanged, look)
	trove:Connect(economy.Refused, function()
		if card and not economy.isWaiting(WAIT) and wasAsked() then
			card.shake()
		end
	end)
	look()
end

return PenRoom
