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

-- Whether the card goes first, for who has the coins; nil when there is none, at the top level or before it is known.
local function placeOf(ctx: ClientContext): boolean?
	local economy = ctx.EconomyControls
	local hasNext = UpgradeRules.price(NAME, economy.upgrades().Pen) ~= nil
	return if hasNext and economy.isLoaded("upgrades") then PenRoom.canBuy(ctx) else nil
end

-- Whether the window `panel` has been open for long enough for a press on it to be meant.
local function settler(
	ctx: ClientContext,
	panel: ClientContext.PanelName,
	trove: Packages.Trove
): () -> boolean
	local clock = ctx.deps.clock or os.clock
	local openedAt = if ctx.PanelControls.current() == panel then clock() else nil
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		openedAt = if current == panel then clock() else nil
	end)
	return function(): boolean
		return openedAt ~= nil and clock() - openedAt >= SETTLE_SECONDS
	end
end

-- Writes `card` as `ctx` has the player: it calls who has the coins for it.
local function write(card: UpgradeCard.Handle, ctx: ClientContext)
	local economy = ctx.EconomyControls
	local isWaiting = economy.isWaiting(WAIT)
	card.update({
		level = economy.upgrades().Pen,
		coins = economy.coins(),
		hasCart = ctx.CartControls.view() ~= nil,
		isWaiting = isWaiting,
	})
	card.call(PenRoom.canBuy(ctx) and not isWaiting)
end

-- Calls `look` now and when what the card says may be another. What came while the window was open has its place once it
-- is closed.
local function follow(ctx: ClientContext, look: () -> (), trove: Packages.Trove)
	local economy = ctx.EconomyControls
	trove:Connect(economy.UpgradesChanged, look)
	trove:Connect(economy.CoinsChanged, look)
	trove:Connect(economy.WaitingChanged, look)
	trove:Connect(ctx.PanelControls.Changed, look)
	look()
end

-- Keeps the card in `shelf`, of the window `panel`, until `trove` is cleaned. Coins that come with the window open move no
-- card, or a press would land on another one. `changed` is called when what the player can do may be another.
function PenRoom.follow(
	shelf: ScrollingFrame,
	ctx: ClientContext,
	panel: ClientContext.PanelName,
	changed: () -> (),
	trove: Packages.Trove
)
	local economy, visit = ctx.EconomyControls, trove:Extend()
	local card: UpgradeCard.Handle?, shownFirst = nil, nil :: boolean?
	local isSettled, asked = settler(ctx, panel, trove), false
	-- Its place, and that of the focus, are given to a card as it is made.
	local function build(isFirst: boolean): UpgradeCard.Handle
		return UpgradeCard.new(shelf, {
			name = NAME,
			order = if isFirst then FIRST else LAST,
			-- A window that comes on its own gives the focus of a gamepad to what does not spend at one press.
			focus = LAST,
			clock = ctx.deps.clock or os.clock,
			onBuy = function()
				if isSettled() then
					asked = true
					economy.buy(NAME)
				end
			end,
		}, visit)
	end
	local function look()
		local isFirst = placeOf(ctx)
		local isAnother = isFirst ~= shownFirst
		if isAnother and (isFirst == nil or card == nil or not isSettled()) then
			shownFirst = isFirst
			visit:Clean()
			card = if isFirst == nil then nil else build(isFirst)
		end
		if card then
			write(card, ctx)
		end
		changed()
	end
	trove:Connect(economy.Refused, function()
		if asked and card and not economy.isWaiting(WAIT) then
			asked = false
			card.shake()
		end
	end)
	trove:Connect(ctx.PanelControls.Changed, function()
		asked = false
	end)
	follow(ctx, look, trove)
end

return PenRoom
