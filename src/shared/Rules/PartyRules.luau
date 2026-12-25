--!strict
-- PartyRules: how much of a party a delivery is (J3-T2 of spec 007): what it adds to the pen each second,
-- which of its beasts is told, and whether it is a premiere: the first of an Epic or Legendary species, or
-- the first of any species in Crystal or in Shadow; and whether it is the very first beast of the player.
local Beast = require(script.Parent.Parent.Types.Beast)
local Collection = require(script.Parent.Parent.Types.Collection)
local Economy = require(script.Parent.Parent.Types.Economy)
local Moments = require(script.Parent.Parent.Types.Moments)
local BeastRegistry = require(script.Parent.BeastRegistry)
local CollectionRules = require(script.Parent.CollectionRules)
local EconomyRules = require(script.Parent.EconomyRules)

type PenEntry = Economy.PenEntry

export type Party = Moments.Party

-- What has a premiere of its own.
local HIGH: { [Beast.Rarity]: boolean } = { Epic = true, Legendary = true }
table.freeze(HIGH)
local SPLENDID: { [string]: boolean } = { Crystal = true, Shadow = true }
table.freeze(SPLENDID)

local PartyRules = {}

-- Whether `entry` is the first of its kind for a player who had `had`.
local function isPremiere(entry: PenEntry, had: Collection.Obtained): boolean
	local forms = had[entry.species]
	local form = CollectionRules.formOf(entry)
	if SPLENDID[form] and not (forms and forms[form]) then
		return true
	end
	return forms == nil and HIGH[BeastRegistry.get(entry.species).rarity] == true
end

-- Whether `one` is told before `other`.
local function goesBefore(one: PenEntry, other: PenEntry, had: Collection.Obtained): boolean
	local first, second = isPremiere(one, had), isPremiere(other, had)
	if first ~= second then
		return first
	end
	return EconomyRules.beastRate(one) > EconomyRules.beastRate(other)
end

-- The party of `entries`, which have just come into `pen`, where they already are and which makes `rate`
-- coins per second, for a player whose collection was `known`, or nil while it has not come. What a beast adds is
-- its share of that rate: the Feeder and the passes multiply them all alike. Nil without a beast or without a
-- rate.
function PartyRules.of(
	entries: { PenEntry },
	pen: { PenEntry },
	rate: number,
	known: Collection.Obtained?
): Party?
	local had: Collection.Obtained = known or {}
	local plain = 0
	for _, entry in pen do
		plain += EconomyRules.beastRate(entry)
	end
	local best = entries[1]
	if best == nil or plain <= 0 or rate <= 0 then
		return nil
	end
	local total = 0
	for _, entry in entries do
		total += EconomyRules.beastRate(entry)
		if goesBefore(entry, best, had) then
			best = entry
		end
	end
	local factor = rate / plain
	return {
		best = best,
		coins = EconomyRules.beastRate(best) * factor,
		total = total * factor,
		isPremiere = isPremiere(best, had),
		isFirst = known ~= nil and next(known) == nil,
	}
end

return PartyRules
