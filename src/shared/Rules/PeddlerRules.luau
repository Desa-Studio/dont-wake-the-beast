--!strict
-- PeddlerRules: when the night peddler comes and goes, where he walks, what he brings and what he asks for it
-- (spec 009, K). It all follows from the clock of the night, and nothing is drawn by chance: every server and
-- every client knows it without telling each other.
local Night = require(script.Parent.Parent.Config.Night)
local Config = require(script.Parent.Parent.Config.Peddler)
local BeastRegistry = require(script.Parent.BeastRegistry)
local EconomyRules = require(script.Parent.EconomyRules)
local TreadmillRules = require(script.Parent.TreadmillRules)
local Collection = require(script.Parent.Parent.Types.Collection)
local Types = require(script.Parent.Parent.Types.Peddler)
local WorldLayout = require(script.Parent.WorldLayout)

type Ware = Config.Ware
type Offer = Types.Offer

-- What he brings a player and its prices depend on: the farthest biome they have open, the coins per second of
-- their pen, the level of their treadmill, the Speed per second they train there without an Energy Drink and the
-- species they brought home.
export type Buyer = {
	read biome: string,
	read penRate: number,
	read treadmill: number,
	read speedPerSecond: number,
	read collection: Collection.Obtained,
}

-- How much of the walk back he spends turning around.
local TURNING = 0.12
-- A player who is in the circle is out of it this many studs farther: at its edge its window would come and go.
local LEAVE_MARGIN = 1

local PeddlerRules = {}

-- Whether he comes with the night `index`.
function PeddlerRules.comesWith(index: number): boolean
	return index % Config.EveryNights == Config.NightTurn
end

-- The night of the visit that is there at `now`, up to the night after it, or else of the next one.
local function visitAt(now: number): number
	local index = math.floor(now / Night.EverySeconds)
	return index + (Config.NightTurn - index) % Config.EveryNights
end

-- Returns where he is at `now`, in seconds of the clock of the night.
function PeddlerRules.at(now: number): Types.Moment
	local visit = visitAt(now)
	local closesAt = (visit + 1) * Night.EverySeconds - Night.WarnSeconds
	if now >= closesAt + Config.LeaveSeconds then
		visit += Config.EveryNights
		closesAt += Config.EveryNights * Night.EverySeconds
	end
	local comesAt = visit * Night.EverySeconds
	local opensAt = comesAt + Config.ComeSeconds
	local phase: Types.Phase, share = "Away", 0
	if now >= closesAt then
		phase, share = "Leaving", (now - closesAt) / Config.LeaveSeconds
	elseif now >= opensAt then
		phase, share = "Open", (now - opensAt) / (closesAt - opensAt)
	elseif now >= comesAt then
		phase, share = "Coming", (now - comesAt) / Config.ComeSeconds
	end
	return table.freeze({
		phase = phase,
		visit = visit,
		share = share,
		opensAt = opensAt,
		closesAt = closesAt,
	})
end

-- Returns `moment` for one who does not come.
function PeddlerRules.notComing(moment: Types.Moment): Types.Moment
	return table.freeze({
		phase = "Away" :: Types.Phase,
		visit = moment.visit,
		share = 0,
		opensAt = moment.opensAt,
		closesAt = moment.closesAt,
	})
end

-- Returns how far he is from the woods, 0, to his place, 1, at `moment`, and how many degrees he is turned from the
-- way he comes in.
function PeddlerRules.place(moment: Types.Moment): (number, number)
	if moment.phase == "Coming" then
		return moment.share, 0
	elseif moment.phase == "Open" then
		return 1, 0
	elseif moment.phase == "Away" then
		return 0, 0
	end
	local walked = math.max(0, (moment.share - TURNING) / (1 - TURNING))
	return 1 - walked, 180 * math.min(1, moment.share / TURNING)
end

-- Returns `price` in whole coins with two figures that say something, rounded up: 28,800 is 29,000.
function PeddlerRules.tidy(price: number): number
	local step = 10 ^ math.max(0, math.floor(math.log10(math.max(price, 1))) - 1)
	return math.max(1, math.ceil(price / step - 1e-9) * step)
end

-- The beast of `ware` for `buyer`, or nil for a ware that is not one. Only of a species they brought home: the
-- first one of each is for a trip (spec 011, AE). It is of the farthest biome where they have that rarity, or
-- else the best they have; who has none at all finds the first of the game.
local function speciesOf(ware: Ware, buyer: Buyer): string?
	if ware.Goods ~= "Beast" then
		return nil
	end
	local order = WorldLayout.biomes()
	local best = BeastRegistry.inBiome(order[1])[1]
	for index = table.find(order, buyer.biome) or 1, 1, -1 do
		for _, species in BeastRegistry.inBiome(order[index]) do
			if species.rarity == "Legendary" or buyer.collection[species.id] == nil then
				continue
			elseif species.rarity == ware.Rarity then
				return species.id
			elseif species.coinsPerSecond > best.coinsPerSecond then
				best = species
			end
		end
	end
	return best.id
end

-- Returns what `buyer` finds of `ware`, not sold yet.
function PeddlerRules.offerOf(ware: Ware, buyer: Buyer): Offer
	local species = speciesOf(ware, buyer)
	local price = math.max(ware.Floor or 0, (ware.PenSeconds or 0) * buyer.penRate)
	if species then
		local entry = { species = species, mutation = ware.Mutation, size = ware.Size }
		price = math.max(price, (ware.BeastSeconds or 0) * EconomyRules.beastRate(entry))
	elseif ware.DrinkShare then
		price = math.max(price, ware.DrinkShare * TreadmillRules.drinkPrice(buyer.treadmill))
	end
	return table.freeze({
		goods = ware.Goods,
		price = PeddlerRules.tidy(price),
		species = species,
		mutation = ware.Mutation,
		size = ware.Size,
		amount = if ware.Goods == "Speed" then buyer.speedPerSecond * Config.TrainSeconds else nil,
		isSold = false,
	})
end

-- Returns what is on each shelf in the visit `visit`.
function PeddlerRules.waresOf(visit: number): { Ware }
	local turn = (visit - Config.NightTurn) // Config.EveryNights
	local wares = {}
	for _, shelf in Config.Shelves do
		table.insert(wares, shelf[turn % #shelf + 1])
	end
	return wares
end

-- Returns what `buyer` finds in the visit `visit`, one offer per shelf, without what `bought` says they took in it.
function PeddlerRules.offers(visit: number, buyer: Buyer, bought: Types.Bought?): { Offer }
	local offers: { Offer } = {}
	for shelf, ware in PeddlerRules.waresOf(visit) do
		local offer = PeddlerRules.offerOf(ware, buyer)
		local isSold = bought ~= nil
			and bought.visit == visit
			and table.find(bought.shelves, shelf) ~= nil
		table.insert(offers, if isSold then PeddlerRules.sold(offer) else offer)
	end
	table.freeze(offers)
	return offers
end

-- Returns `offer` once somebody took it.
function PeddlerRules.sold(offer: Offer): Offer
	-- Reason: a copy of a frozen record, to change one field of it.
	local taken = table.clone(offer) :: any
	taken.isSold = true
	return table.freeze(taken)
end

-- How far `point` is from the middle of his circle, over the ground.
local function away(point: WorldLayout.Point): number
	return (Vector2.new(point.x, point.z) - Config.At - Config.Circle).Magnitude
end

-- Whether who is at `point` is in his circle, which is a little wider for who already was.
function PeddlerRules.inCircle(point: WorldLayout.Point, wasIn: boolean): boolean
	return away(point) <= Config.CircleSize / 2 + if wasIn then LEAVE_MARGIN else 0
end

-- Whether he sells to who is at `point`.
function PeddlerRules.canReach(point: WorldLayout.Point): boolean
	return away(point) <= Config.ReachStuds
end

return PeddlerRules
