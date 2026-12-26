--!strict
-- PenShelf: the shelf of beasts to sell of the windows of the pen and of the full pen: a card per beast
-- (PenCard), who of them follows the player, and the sale of one of them at a time. The first press asks,
-- while its button turns red and pulses, and a second one within ConfirmSeconds sells; then every card waits
-- for the server. A refusal gives the buttons back and shakes the card. The one that sleeps in the Dream Bed
-- is not for sale: its button wakes it up, with two presses too. A beast that stays keeps its card.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CompanionRules = require(ReplicatedStorage.Shared.Rules.CompanionRules)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Motion = require(script.Parent.Parent.Motion)
local Theme = require(script.Parent.Parent.Theme)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PanelCards = require(script.Parent.PanelCards)
local PanelMoves = require(script.Parent.PanelMoves)
local PanelWindow = require(script.Parent.PanelWindow)
local PenBed = require(script.Parent.PenBed)
local PenCard = require(script.Parent.PenCard)
local PenOffers = require(script.Parent.PenOffers)

type ClientContext = ClientContext.ClientContext
type PenEntry = Economy.PenEntry

local PANELS = Theme.Panels
local AHEAD = ThemeWindows.Beast.Ahead
-- How often the shelf looks again at what it draws.
local LOOK_SECONDS = 1
-- The player left the cards alone once they pressed none and moved none for so long.
local IDLE_SECONDS = 1
local DREAM = PenBed.WAIT

export type Props = {
	-- The panel the shelf is in: closed, it forgets the sale that waits for its second press.
	read panel: ClientContext.PanelName,
	-- What each card is called, before its place in the pen.
	read name: string,
	-- What EconomyControls.isWaiting calls the sale, and what asks for it.
	read waitKey: string,
	read sell: (index: number, entry: PenEntry) -> (),
	-- Seconds the pen may come after the answer of a sale: without it by then, there was no sale.
	read graceSeconds: number,
	-- Whether each card has the button that has its beast follow the player (spec 007, M1) and those of the
	-- Dream Bed (spec 010, P).
	read follows: boolean?,
	-- Whether the beast that makes the least goes first, and not the one that arrives.
	read leastFirst: boolean?,
}

type Offer = PenOffers.Offer

-- The offers, the one that waits for its second press with until when it counts, and the one that is
-- sold, with until when the pen may come once the request waits no more.
type View = {
	ctx: ClientContext,
	props: Props,
	clock: () -> number,
	shelf: ScrollingFrame,
	offers: { Offer },
	asked: { offer: Offer, limit: number }?,
	sold: { offer: Offer, limit: number? }?,
	-- The one that goes into the Dream Bed or out of it.
	turned: Offer?,
	-- Until when it moves to a beast that would grow, just after it opened (PenBed.reveal).
	revealUntil: number,
	-- When the player last pressed a card or moved the shelf.
	touchedAt: number,
}

export type Handle = {
	read shelf: ScrollingFrame,
	-- Offers `arriving`, if there is one, and the beasts of `pen`.
	read show: (arriving: PenEntry?, pen: { PenEntry }) -> (),
	-- Whether the cards may move: the shelf is at its start, no sale is halfway and the player has no finger or mouse
	-- on any of them.
	read isIdle: () -> boolean,
}

local PenShelf = {}

-- Whether a sale waits for the server, also one whose beast already left the pen.
local function isBusy(view: View): boolean
	return view.sold ~= nil or view.ctx.EconomyControls.isWaiting(view.props.waitKey)
end

local function isIdle(view: View): boolean
	local isTouched = view.clock() - view.touchedAt < IDLE_SECONDS
	if isTouched or view.asked or isBusy(view) or view.shelf.CanvasPosition.X > 1 then
		return false
	end
	for _, piece in view.shelf:GetDescendants() do
		if piece:IsA("GuiButton") and piece.GuiState ~= Enum.GuiState.Idle then
			return false
		end
	end
	return true
end

-- Writes each button as its sale is: while one waits for the server the others wait too, because any
-- sale moves the places of the pen.
local function refresh(view: View)
	local sold, asked, busy = view.sold, view.asked, isBusy(view)
	local isTurning = view.ctx.EconomyControls.isWaiting(DREAM)
	for _, offer in view.offers do
		local state: PanelWindow.SaleState = "ready"
		if busy then
			state = if sold and sold.offer == offer then "waiting" else "off"
		elseif asked and asked.offer == offer then
			state = "confirm"
		elseif isTurning and view.turned == offer then
			state = if offer.entry.wakesAt then "waiting" else "off"
		end
		offer.card.setSale(state)
	end
end

-- Puts the beast of `offer` in the Dream Bed or takes it out: with no sale halfway, which would move its place.
local function turn(view: View, offer: Offer)
	local economy = view.ctx.EconomyControls
	if isBusy(view) or economy.isWaiting(DREAM) then
		return
	end
	view.asked, view.turned = nil, offer
	economy.dream(offer.index, offer.entry, offer.entry.wakesAt == nil)
	refresh(view)
	PenBed.refresh(view.ctx, view.offers, view.turned)
end

-- Says on the cards who follows the player: all of those alike, since any of them may be the one.
local function refreshFollow(view: View)
	if not view.props.follows then
		return
	end
	local companions = view.ctx.CompanionControls
	local current, waiting = companions.current(), companions.waiting()
	for _, offer in view.offers do
		local key = CompanionRules.keyOf(offer.entry)
		offer.card.setFollow(
			if key == waiting then "waiting" elseif key == current then "following" else "ready"
		)
	end
end

local function press(view: View, offer: Offer)
	view.touchedAt = view.clock()
	if isBusy(view) then
		return
	end
	local asked, now = view.asked, view.clock()
	local limit = if asked and asked.offer == offer then asked.limit else nil
	local answer = PanelWindow.answer(now, limit)
	if answer == "confirm" and offer.entry.wakesAt then
		turn(view, offer)
	elseif answer == "confirm" then
		view.asked, view.sold = nil, { offer = offer, limit = nil }
		view.props.sell(offer.index, offer.entry)
	elseif answer == "ask" then
		view.asked = { offer = offer, limit = now + PANELS.ConfirmSeconds }
	end
	refresh(view)
end

-- A new offer of `entry`.
local function build(view: View, entry: PenEntry, isNew: boolean): Offer
	local offer: Offer
	local isHome = view.props.follows
	local canPress = isHome or entry.wakesAt == nil
	local card = PenCard.new(view.shelf, {
		entry = entry,
		isNew = isNew,
		beastView = view.ctx.BeastView,
		onPress = if canPress
			then function()
				press(view, offer)
			end
			else nil,
		onFollow = if isHome
			then function()
				view.ctx.CompanionControls.choose(entry)
			end
			else nil,
		onGrow = if isHome and DreamRules.canGrow(entry)
			then function()
				turn(view, offer)
			end
			else nil,
	})
	offer = { entry = entry, index = -1, card = card }
	return offer
end

-- Draws the beasts of the cards in sight, or about to come, and forgets the rest.
local function look(view: View)
	local shelf = view.shelf
	local from = shelf.AbsolutePosition.X - AHEAD
	local to = shelf.AbsolutePosition.X + shelf.AbsoluteSize.X + AHEAD
	local isOpen = view.ctx.PanelControls.current() == view.props.panel
	for _, offer in view.offers do
		local left = offer.card.place.AbsolutePosition.X
		local right = left + offer.card.place.AbsoluteSize.X
		offer.card.setSeen(isOpen and right > from and left < to)
	end
end

-- Where on the shelf the focus is, or nil when it is not there.
local function focusedAt(view: View): number?
	local selected = view.ctx.deps.selected
	local current = if selected then selected() else nil
	if current then
		for at, offer in view.offers do
			if current:IsDescendantOf(offer.card.place) then
				return at
			end
		end
	end
	return nil
end

-- The offers of `arriving` and of the beasts of `pen`. With fewer beasts the one that left is the one sold, and
-- otherwise the one that went to bed: of two alike, the card that goes is its own.
local function arrange(view: View, arriving: PenEntry?, pen: { PenEntry }): { Offer }
	local isFewer = #pen + (if arriving then 1 else 0) < #view.offers
	local gone = if isFewer then view.sold and view.sold.offer else view.turned
	local before: PenOffers.Before = { offers = view.offers, gone = gone }
	local function make(entry: PenEntry, isNew: boolean): Offer
		return build(view, entry, isNew)
	end
	local offers = PenOffers.arrange(before, arriving, pen, view.props.name, make)
	if view.props.leastFirst then
		PenOffers.leastFirst(offers)
	end
	return offers
end

-- Offers `arriving` and the beasts of `pen`, and goes on with the sale that asks or that waits.
local function show(view: View, arriving: PenEntry?, pen: { PenEntry })
	local focused = focusedAt(view)
	local held = if focused then view.offers[focused] else nil
	local count = #view.offers
	local offers = arrange(view, arriving, pen)
	view.offers = offers
	-- With fewer beasts, the one that was sold is gone, even if another one like it took its card. The pen
	-- may also change for something else before the answer.
	local sold = view.sold
	if sold and (#offers < count or not table.find(offers, sold.offer)) then
		view.sold = nil
	end
	-- A sale that waits for its second press stays with its beast, if it stays.
	if view.asked and not table.find(offers, view.asked.offer) then
		view.asked = nil
	end
	if view.turned and not table.find(offers, view.turned) then
		view.turned = nil
	end
	refresh(view)
	refreshFollow(view)
	PenBed.refresh(view.ctx, view.offers, view.turned)
	look(view)
	-- The focus of the card of a beast that was sold goes to the one that took its place, not to the first.
	if focused and held and #offers > 0 and not table.find(offers, held) then
		Motion.focusFirst(offers[math.min(focused, #offers)].card.place)
	end
end

-- Gives the buttons back, to try again.
local function settle(view: View)
	view.asked, view.sold = nil, nil
	refresh(view)
end

-- Lets the confirmation run out, and the sale when the server never answered or the pen stayed as it was.
local function expire(view: View)
	local now, asked, sold = view.clock(), view.asked, view.sold
	if asked and now >= asked.limit then
		settle(view)
	elseif sold and not view.ctx.EconomyControls.isWaiting(view.props.waitKey) then
		sold.limit = sold.limit or now + view.props.graceSeconds
		if now >= (sold.limit :: number) then
			settle(view)
		end
	end
end

-- Shakes the card of what the server refused.
local function shakeRefused(view: View)
	local economy, sold, turned = view.ctx.EconomyControls, view.sold, view.turned
	if sold and not economy.isWaiting(view.props.waitKey) then
		settle(view)
		sold.offer.card.shake()
	end
	if turned and not economy.isWaiting(DREAM) then
		view.turned = nil
		turned.card.shake()
	end
end

-- The window opened or closed: a confirmation does not wait behind a closed one.
local function onPanel(view: View, current: ClientContext.PanelName?)
	local isOpen = current == view.props.panel
	if not isOpen and view.asked then
		settle(view)
	end
	if isOpen and view.props.follows then
		view.revealUntil = view.clock() + PenBed.REVEAL_SECONDS
	end
	PenBed.refresh(view.ctx, view.offers, view.turned)
	look(view)
end

local function follow(view: View, trove: Packages.Trove)
	local ctx = view.ctx
	local economy, frame = ctx.EconomyControls, ctx.deps.frame
	if frame then
		local sinceLook = 0
		trove:Connect(frame, function(step: number)
			debug.profilebegin("PenShelf")
			expire(view)
			if view.clock() < view.revealUntil then
				PenBed.reveal(ctx, view.shelf, view.offers)
			end
			-- The meshes of a creature may come after its card.
			sinceLook += step
			if sinceLook >= LOOK_SECONDS then
				sinceLook = 0
				look(view)
				PenBed.refresh(view.ctx, view.offers, view.turned)
			end
			for _, offer in view.offers do
				offer.card.sway(step)
			end
			debug.profileend()
		end)
	end
	trove:Connect(economy.WaitingChanged, function()
		refresh(view)
		PenBed.refresh(view.ctx, view.offers, view.turned)
	end)
	if view.props.follows then
		trove:Connect(ctx.CompanionControls.Changed, function()
			refreshFollow(view)
		end)
	end
	trove:Connect(economy.Refused, function()
		shakeRefused(view)
	end)
	trove:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		onPanel(view, current)
	end)
	trove:Connect(view.shelf:GetPropertyChangedSignal("CanvasPosition"), function()
		view.touchedAt = view.clock()
	end)
	for _, property in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteSize" } do
		trove:Connect(view.shelf:GetPropertyChangedSignal(property), function()
			look(view)
		end)
	end
end

-- Builds an empty shelf in `parent`, owned by `trove`.
function PenShelf.new(
	parent: Instance,
	ctx: ClientContext,
	props: Props,
	trove: Packages.Trove
): Handle
	local shelf = PanelCards.shelf(parent, "Beasts")
	local view: View = {
		ctx = ctx,
		props = props,
		clock = ctx.deps.clock or os.clock,
		shelf = shelf,
		offers = {},
		asked = nil,
		sold = nil,
		turned = nil,
		revealUntil = 0,
		touchedAt = -math.huge,
	}
	trove:Add(function()
		for _, offer in view.offers do
			offer.card.destroy()
		end
	end)
	follow(view, trove)
	PanelMoves.enterShelf(shelf, ctx, props.panel, trove)
	return table.freeze({
		shelf = shelf,
		show = function(arriving: PenEntry?, pen: { PenEntry })
			show(view, arriving, pen)
		end,
		isIdle = function(): boolean
			return isIdle(view)
		end,
	})
end

return PenShelf
