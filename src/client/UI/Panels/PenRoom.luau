--!strict
-- PenRoom: more room for a full pen, on the shelf where its player would have to sell (spec 012, BK): the card of the Pen
-- upgrade, the same as in its own window, which one press buys. It goes first and calls while they have the coins, and
-- after the beasts, with what is missing, while they do not. At the top level there is none.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UpgradeRules = require(ReplicatedStorage.Shared.Rules.UpgradeRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Theme = require(script.Parent.Parent.Theme)
local PenShelf = require(script.Parent.PenShelf)
local UpgradeCard = require(script.Parent.UpgradeCard)

type ClientContext = ClientContext.ClientContext

local NAME = "Pen"
local WAIT = `buy:{NAME}`
-- Before every beast, and after them, before the X of the window for the focus.
local FIRST, LAST = -1, Theme.Sizes.WindowClose.Order - 1
-- The window opens on its own, before who is still walking and jumping: a press this soon was not for it.
local SETTLE_SECONDS = 0.5
-- How long the card takes to make itself room, about.
local GROW_SECONDS = 0.3
-- How often it looks whether the card that waits for its place may take it.
local LOOK_SECONDS = 0.25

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

-- Whether the window `panel` has been open for long enough for a press on it to be meant; and what counts from now again,
-- for the card that has just come under the finger.
local function settler(
	ctx: ClientContext,
	panel: ClientContext.PanelName,
	trove: Packages.Trove
): (() -> boolean, () -> ())
	local clock = ctx.deps.clock or os.clock
	local since = if ctx.PanelControls.current() == panel then clock() else nil
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		since = if current == panel then clock() else nil
	end)
	return function(): boolean
		return since ~= nil and clock() - since >= SETTLE_SECONDS
	end, function()
		since = clock() + GROW_SECONDS
	end
end

-- Whether the card of `shelf` may go to another place: not while it is bought where it is, nor with the focus of a gamepad on
-- it, which it would lose.
local function isFree(ctx: ClientContext, shelf: PenShelf.Handle): boolean
	local selected = ctx.deps.selected
	local current, card =
		if selected then selected() else nil, shelf.shelf:FindFirstChild(`{NAME}Card`)
	local isFocused = current ~= nil and card ~= nil and current:IsDescendantOf(card)
	return not isFocused and not ctx.EconomyControls.isWaiting(WAIT) and shelf.isIdle()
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

-- Returns what buys the room for a press that `isSettled` says was meant, and calls `refused` if the server does not sell it
-- while the window is still open.
local function buyer(
	ctx: ClientContext,
	isSettled: () -> boolean,
	refused: () -> (),
	trove: Packages.Trove
): () -> ()
	local economy, asked = ctx.EconomyControls, false
	trove:Connect(economy.Refused, function()
		if asked and not economy.isWaiting(WAIT) then
			asked = false
			refused()
		end
	end)
	trove:Connect(ctx.PanelControls.Changed, function()
		asked = false
	end)
	return function()
		if isSettled() then
			asked = true
			economy.buy(NAME)
		end
	end
end

-- Calls `look` now, when what the card says may be another and, while it returns that the card waits for its place, every
-- LOOK_SECONDS.
local function follow(ctx: ClientContext, look: () -> boolean, trove: Packages.Trove)
	local economy, frame = ctx.EconomyControls, ctx.deps.frame
	local isPending = look()
	local function again()
		isPending = look()
	end
	if frame then
		local clock = ctx.deps.clock or os.clock
		local lastLook = clock()
		trove:Connect(frame, function()
			if isPending and clock() - lastLook >= LOOK_SECONDS then
				lastLook = clock()
				again()
			end
		end)
	end
	trove:Connect(economy.UpgradesChanged, again)
	trove:Connect(economy.CoinsChanged, again)
	trove:Connect(economy.WaitingChanged, again)
	trove:Connect(ctx.PanelControls.Changed, again)
end

-- Keeps the card in `shelf`, of the window `panel`, until `trove` is cleaned. Coins that come with the window open bring it
-- to the front once the player leaves the cards alone, or a press would land on another one. `changed` is called when what the player can do may be another.
function PenRoom.follow(
	shelf: PenShelf.Handle,
	ctx: ClientContext,
	panel: ClientContext.PanelName,
	changed: () -> (),
	trove: Packages.Trove
)
	local visit = trove:Extend()
	local card: UpgradeCard.Handle?, shownFirst = nil, nil :: boolean?
	local isSettled, restart = settler(ctx, panel, trove)
	local buy = buyer(ctx, isSettled, function()
		if card then
			card.shake()
		end
	end, trove)
	-- Its place, and that of the focus, are given to a card as it is made.
	local function build(isFirst: boolean, grows: boolean): UpgradeCard.Handle
		return UpgradeCard.new(shelf.shelf, {
			name = NAME,
			order = if isFirst then FIRST else LAST,
			-- A window that comes on its own gives the focus of a gamepad to what does not spend at one press.
			focus = LAST,
			grows = grows,
			clock = ctx.deps.clock or os.clock,
			onBuy = buy,
		}, visit)
	end
	local function look(): boolean
		local isFirst = placeOf(ctx)
		local isAnother = isFirst ~= shownFirst
		local grows = isSettled() and isFirst == true
		local canMove = grows and isFree(ctx, shelf)
		if isAnother and (isFirst == nil or card == nil or canMove or not isSettled()) then
			shownFirst = isFirst
			visit:Clean()
			card = if isFirst == nil then nil else build(isFirst, grows)
			if grows then
				restart()
			end
		end
		if card then
			write(card, ctx)
		end
		changed()
		return isAnother and grows and not canMove
	end
	follow(ctx, look, trove)
end

return PenRoom
