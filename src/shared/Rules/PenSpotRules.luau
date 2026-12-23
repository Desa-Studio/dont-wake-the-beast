--!strict
-- PenSpotRules: which spot of its plot each beast of a pen stands on. A beast keeps its spot for as long
-- as it is in the pen (decision D128): selling one empties one spot and touches no other, so the clients
-- hear of one part and not of a row of them.
local EconomyRules = require(script.Parent.EconomyRules)
local Economy = require(script.Parent.Parent.Types.Economy)

type Entry = Economy.PenEntry

-- A beast on its spot. The very same table goes on from one list to the next while the beast stays.
export type Held = { read spot: number, read entry: Entry }

local PenSpotRules = {}

-- Where in `held`, from `first` on, the first beast like `entry` that is not `used` is, or nil.
local function findAlike(
	held: { Held },
	used: { [Held]: boolean },
	entry: Entry,
	first: number
): number?
	for at = first, #held do
		if not used[held[at]] and EconomyRules.sameEntry(held[at].entry, entry) then
			return at
		end
	end
	return nil
end

-- The beasts of `held` that are still in `entries`, by their place there. In the order of the pen
-- first, which a sale does not change, and then in any order. Of two alike with none between them
-- the last one goes, whichever was sold: nothing tells them apart.
local function stayers(held: { Held }, entries: { Entry }, count: number): { [number]: Held }
	local kept: { [number]: Held } = {}
	local used: { [Held]: boolean } = {}
	local first = 1
	for index = 1, count do
		local at = findAlike(held, used, entries[index], first)
		if at then
			kept[index], used[held[at]] = held[at], true
			first = at + 1
		end
	end
	for index = 1, count do
		local at = if kept[index] then nil else findAlike(held, used, entries[index], 1)
		if at then
			kept[index], used[held[at]] = held[at], true
		end
	end
	return kept
end

-- The beasts of `entries` on their spots, in the order of the pen, when those before were on the spots of
-- `held`: the ones that stay keep theirs, and each new one takes the first that is free. There are
-- `spots` of them: a pen above that (decision D64) shows its first beasts.
function PenSpotRules.settle(held: { Held }, entries: { Entry }, spots: number): { Held }
	local count = math.min(#entries, spots)
	local kept = stayers(held, entries, count)
	local taken: { [number]: boolean } = {}
	for _, beast in kept do
		taken[beast.spot] = true
	end
	local settled: { Held } = {}
	local free = 1
	for index = 1, count do
		local beast = kept[index]
		if beast == nil then
			while taken[free] do
				free += 1
			end
			taken[free] = true
			beast = { spot = free, entry = entries[index] }
		end
		settled[index] = beast
	end
	return settled
end

return PenSpotRules
