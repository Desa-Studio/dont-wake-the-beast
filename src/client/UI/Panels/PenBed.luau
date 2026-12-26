--!strict
-- PenBed: what the cards of the shelf of the pen (PenShelf) say of the Dream Bed: that it is free, taken or closed,
-- how long the one in it has left and, while a first nap is what the player is asked for, which button calls them
-- (spec 011, AJ).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Motion = require(script.Parent.Parent.Motion)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PenCard = require(script.Parent.PenCard)

type ClientContext = ClientContext.ClientContext
type Offer = { entry: Economy.PenEntry, index: number, card: PenCard.Handle }

local AHEAD = ThemeWindows.Beast.Padding
local PANEL: ClientContext.PanelName = "Pen"

local PenBed = {}

-- What EconomyControls.isWaiting calls a request about the Dream Bed.
PenBed.WAIT = "dream"
-- How long after the window opens the shelf still moves to a beast: it grows as it opens, and its cards with it.
PenBed.REVEAL_SECONDS = 0.6

-- Whether a first nap is what the player is asked for now.
local function isAsked(ctx: ClientContext): boolean
	local view = ctx.GoalControls.view()
	return view ~= nil and view.goal.Kind == "nap" and not view.isMet
end

local function isOpen(ctx: ClientContext): boolean
	return ctx.PanelControls.current() == PANEL
end

-- The first of `offers` that would grow.
local function firstOf(offers: { Offer }): Offer?
	for _, offer in offers do
		if DreamRules.canGrow(offer.entry) then
			return offer
		end
	end
	return nil
end

-- Says on the cards of `offers` how the bed is; `turned` is the one that goes into it or out of it.
function PenBed.refresh(ctx: ClientContext, offers: { Offer }, turned: Offer?)
	local economy, clock = ctx.EconomyControls, ctx.deps.serverTime
	local isTurning = economy.isWaiting(PenBed.WAIT)
	local bed = economy.bedState()
	-- One button alone calls: all of them at once would point nowhere.
	local calling = if bed == "ready" and isOpen(ctx) and isAsked(ctx) then firstOf(offers) else nil
	for _, offer in offers do
		local wakesAt = offer.entry.wakesAt
		if wakesAt and clock then
			offer.card.setLeft(DreamRules.left(wakesAt, clock()))
		elseif isTurning and turned == offer then
			offer.card.setGrow("waiting")
		else
			offer.card.setGrow(if offer == calling then "calling" else bed)
		end
	end
end

-- Moves `shelf` to the first of `offers` that would grow, if a first nap is asked for and its card is not whole in
-- sight. The focus of a gamepad goes too: two presses on a sale that nobody sees would sell.
function PenBed.reveal(ctx: ClientContext, shelf: ScrollingFrame, offers: { Offer })
	if not isAsked(ctx) then
		return
	end
	local offer = firstOf(offers)
	if offer == nil then
		return
	end
	local place = offer.card.place
	local left = place.AbsolutePosition.X - shelf.AbsolutePosition.X - AHEAD
	local right = left + place.AbsoluteSize.X + 2 * AHEAD - shelf.AbsoluteSize.X
	local off = if left < 0 then left else math.max(0, right)
	if math.abs(off) >= 1 then
		shelf.CanvasPosition += Vector2.new(off, 0)
	end
	-- The focus comes into the window on its own time, before or after the shelf moves.
	local selected = ctx.deps.selected
	local current = if selected then selected() else nil
	if current and current:IsDescendantOf(shelf) and not current:IsDescendantOf(place) then
		Motion.focusFirst(place)
	end
end

return PenBed
