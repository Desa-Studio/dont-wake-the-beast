--!strict
-- PenOffers: which card each beast of a shelf has (PenShelf), and in which order they go. A beast that stays keeps its
-- card; one that left loses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local PanelWindow = require(script.Parent.PanelWindow)
local PenCard = require(script.Parent.PenCard)

type PenEntry = Economy.PenEntry

-- A beast on the shelf, at its place in the pen; 0 is the one that arrives.
export type Offer = { entry: PenEntry, index: number, card: PenCard.Handle }

-- The offers there were, and the one whose beast is the first to go of two alike.
export type Before = { read offers: { Offer }, read gone: Offer? }

local PenOffers = {}

-- The offers of `arriving` and of the beasts of `pen`: the card of a beast that stays goes with it to its place, one of
-- a beast that left goes, and `build` makes that of a new one. Each is called `name` and its place.
function PenOffers.arrange(
	before: Before,
	arriving: PenEntry?,
	pen: { PenEntry },
	name: string,
	build: (entry: PenEntry, isNew: boolean) -> Offer
): { Offer }
	local first, left, leaving = nil :: Offer?, {}, nil :: Offer?
	for _, offer in before.offers do
		if offer.index == 0 then
			first = offer
		elseif offer == before.gone then
			leaving = offer
		else
			table.insert(left, offer)
		end
	end
	if leaving then
		table.insert(left, leaving)
	end
	local offers: { Offer } = {}
	local function place(offer: Offer, index: number)
		offer.index = index
		offer.card.place.Name = `{name}{index}`
		offer.card.setOrder(index)
		table.insert(offers, offer)
	end
	if arriving then
		if first and PanelWindow.same(first.entry, arriving) then
			place(first, 0)
			first = nil
		else
			place(build(arriving, true), 0)
		end
	end
	for index, entry in pen do
		place(PanelWindow.takeAlike(left, entry) or build(entry, false), index)
	end
	if first then
		first.card.destroy()
	end
	for _, offer in left do
		offer.card.destroy()
	end
	return offers
end

-- Puts `offers` from the one that makes the least to the best, with the one in the Dream Bed, which is not for sale,
-- after them all.
function PenOffers.leastFirst(offers: { Offer })
	local sorted = table.clone(offers)
	local function worth(offer: Offer): number
		return if offer.entry.wakesAt then math.huge else EconomyRules.beastRate(offer.entry)
	end
	table.sort(sorted, function(a: Offer, b: Offer): boolean
		local one, other = worth(a), worth(b)
		return if one == other then a.index < b.index else one < other
	end)
	for order, offer in sorted do
		offer.card.setOrder(order)
	end
end

return PenOffers
