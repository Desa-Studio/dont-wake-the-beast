--!strict
-- EconomyRules: what beasts and pens make, the coins on a pen as a function of time, what an
-- absence adds, what a collect moves and what a sale pays (decision D63). Every instant arrives
-- as `now`: server time for an Uncollected, Unix time for the profile's settledAt.
local BeastRegistry = require(script.Parent.BeastRegistry)
local Economy = require(script.Parent.Parent.Config.Economy)
local Mutations = require(script.Parent.Parent.Config.Mutations)
local Upgrades = require(script.Parent.Parent.Config.Upgrades)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local RebirthRules = require(script.Parent.RebirthRules)
local SizeRules = require(script.Parent.SizeRules)

type PenEntry = EconomyTypes.PenEntry
type Uncollected = EconomyTypes.Uncollected

local Feeder = Upgrades.Feeder

local EconomyRules = {}

local function make(value: number, at: number, rate: number): Uncollected
	return table.freeze({ value = value, at = at, rate = rate })
end

-- The coins per second one beast makes: its species' coinsPerSecond times its mutation's Coins
-- and its size's. Throws for a species BeastRegistry does not know.
function EconomyRules.beastRate(entry: PenEntry): number
	local species = BeastRegistry.get(entry.species)
	local mutation = entry.mutation
	local factor = if mutation then Mutations[mutation].Coins else 1
	return species.coinsPerSecond * factor * SizeRules.coins(entry.size)
end

-- Whether `a` and `b` are the same kind of beast: same species, same mutation and same size. What
-- a sale names has to match the beast in that place this way (decisions D66 and D96).
function EconomyRules.sameEntry(a: PenEntry, b: PenEntry): boolean
	return a.species == b.species and a.mutation == b.mutation and a.size == b.size
end

-- The coins per second a pen makes: the sum of its beasts, plus Feeder.Step per Feeder level,
-- times `bonus` (the passes, 1 without any). Throws for a Feeder level that is not a whole number
-- from 0 to Feeder.MaxLevel, and for a bonus that is not above 0.
function EconomyRules.rate(entries: { PenEntry }, feederLevel: number, bonus: number): number
	if not (feederLevel >= 0 and feederLevel <= Feeder.MaxLevel and feederLevel % 1 == 0) then
		local range = `a whole number from 0 to {Feeder.MaxLevel}`
		error(`EconomyRules.rate: feederLevel must be {range}, got {feederLevel}`)
	end
	if not (bonus > 0) then
		error(`EconomyRules.rate: bonus must be above 0, got {bonus}`)
	end
	local total = 0
	for _, entry in entries do
		total += EconomyRules.beastRate(entry)
	end
	return total * (1 + Feeder.Step * feederLevel) * bonus
end

-- The coins on the pen at `now`, with no cap. A moment before `state.at` (a client behind the
-- server) reads `state.value`.
function EconomyRules.accrued(state: Uncollected, now: number): number
	return state.value + state.rate * math.max(0, now - state.at)
end

-- The instant a state rewritten at `now` starts from: never before `state.at`, so a `now` behind it
-- does not count the seconds between them twice.
local function settledAt(state: Uncollected, now: number): number
	return math.max(now, state.at)
end

-- The coins accrued until `now`, making `rate` coins per second from then on.
function EconomyRules.settle(state: Uncollected, now: number, rate: number): Uncollected
	return make(EconomyRules.accrued(state, now), settledAt(state, now), rate)
end

-- How long a player whose pen was last settled at `last` was away at `now` (Unix time): nothing for a
-- profile never settled (`last` 0) or a clock that went back.
function EconomyRules.away(last: number, now: number): number
	return if last > 0 then math.max(0, now - last) else 0
end

-- The most an absence pays a player with `rebirths` whose pen makes `rate` coins per second, with the
-- `bonus` of their passes in it: OfflineCapSeconds of the pen, and no more than OfflineShare of the next
-- rebirth, times `bonus`, so that something is left to want. OfflineFloorSeconds of the pen at least; after
-- the last rebirth there is nothing left to save for, and only the time counts.
function EconomyRules.awayMost(rate: number, rebirths: number, bonus: number): number
	local whole = rate * Economy.OfflineCapSeconds
	local step = RebirthRules.next(rebirths)
	if step == nil then
		return whole
	end
	local share = step.Coins * Economy.OfflineShare * bonus
	return math.min(whole, math.max(share, rate * Economy.OfflineFloorSeconds))
end

-- What the pen of that player made between `last` and `now` (Unix time), awayMost at most. Nothing for a
-- profile never settled (`last` 0) or a clock that went back.
function EconomyRules.offline(
	rate: number,
	last: number,
	now: number,
	rebirths: number,
	bonus: number
): number
	local made = rate * EconomyRules.away(last, now)
	return math.min(made, EconomyRules.awayMost(rate, rebirths, bonus))
end

-- The whole coins on the pen at `now`, and the pen left with the fraction, still making the same.
function EconomyRules.collect(state: Uncollected, now: number): (number, Uncollected)
	local total = EconomyRules.accrued(state, now)
	local whole = math.floor(total)
	return whole, make(total - whole, settledAt(state, now), state.rate)
end

-- What selling a beast pays: SellSeconds of what the beast itself makes, without Feeder or passes,
-- rounded down to whole coins.
function EconomyRules.sellValue(entry: PenEntry): number
	return math.floor(Economy.SellSeconds * EconomyRules.beastRate(entry))
end

return EconomyRules
