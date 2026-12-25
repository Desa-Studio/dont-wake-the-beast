--!strict
-- PenBed: what the cards of the shelf of the pen (PenShelf) say of the Dream Bed: that it is free or taken, how
-- long the one in it has left and, while a first nap is what the player is asked for, which buttons call them
-- (spec 011, AJ).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local ThemeWindows = require(script.Parent.Parent.ThemeWindows)
local PenCard = require(script.Parent.PenCard)
local PenFoot = require(script.Parent.PenFoot)

type ClientContext = ClientContext.ClientContext
type Offer = { entry: Economy.PenEntry, index: number, card: PenCard.Handle }

local AHEAD = ThemeWindows.Beast.Padding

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

-- Says on the cards of `offers` how the bed is; `turned` is the one that goes into it or out of it.
function PenBed.refresh(ctx: ClientContext, offers: { Offer }, turned: Offer?)
	local economy, clock = ctx.EconomyControls, ctx.deps.serverTime
	local isTurning = economy.isWaiting(PenBed.WAIT)
	local isTaken = DreamRules.sleeper(economy.pen()) ~= nil
	local free: PenFoot.GrowState = if isAsked(ctx) then "calling" else "ready"
	for _, offer in offers do
		local wakesAt = offer.entry.wakesAt
		if wakesAt and clock then
			offer.card.setLeft(DreamRules.left(wakesAt, clock()))
		elseif isTurning and turned == offer then
			offer.card.setGrow("waiting")
		else
			offer.card.setGrow(if isTaken then "taken" else free)
		end
	end
end

-- Moves `shelf` to the first of `offers` that would grow, if a first nap is asked for and its card is not whole in
-- sight.
function PenBed.reveal(ctx: ClientContext, shelf: ScrollingFrame, offers: { Offer })
	if not isAsked(ctx) then
		return
	end
	for _, offer in offers do
		if DreamRules.canGrow(offer.entry) then
			local place = offer.card.place
			local edge = shelf.AbsolutePosition.X + shelf.AbsoluteSize.X - AHEAD
			local past = place.AbsolutePosition.X + place.AbsoluteSize.X - edge
			if past > 0 then
				shelf.CanvasPosition += Vector2.new(past, 0)
			end
			return
		end
	end
end

return PenBed
