--!strict
-- HourTurnRules: which sleeping beasts turn into mutated ones as a Golden Hour begins, and into what (spec 012, AS), or
-- turn Golden as a Golden Moon falls (spec 017, LU), from rolls between 0 and 1 the caller makes. Those asleep by then
-- were born with the odds of any day: without this it would only show once they are captured. In the hour each biome gets
-- the share of them that a day of it would give it; in the moon, a number of its own.
local GoldenHour = require(script.Parent.Parent.Config.GoldenHour)
local Mutations = require(script.Parent.Parent.Config.Mutations)
local Night = require(script.Parent.Parent.Config.Night)
local Beast = require(script.Parent.Parent.Types.Beast)
local BeastRegistry = require(script.Parent.BeastRegistry)
local SpawnRules = require(script.Parent.SpawnRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Record = Beast.Record

local HourTurnRules = {}

-- The share of the beasts that is born with a mutation on any day.
local USUAL = 0
for _, mutation in Mutations do
	USUAL += mutation.Chance
end
local SHARE = math.min(1, USUAL * GoldenHour.Factor)

-- Whether `record` is one of those that were born asleep in `biome`: a stray never has a mutation, a Legendary has
-- its own odds and the first beast of a new player stays as the game laid it.
local function counts(record: Record, biome: string): boolean
	local species = BeastRegistry.get(record.species)
	return record.state == "Sleeping"
		and species.biome == biome
		and species.rarity ~= "Legendary"
		and record.stray == nil
		and record.laidFor == nil
end

-- The beasts of `records` that count in `biome`, and those without a mutation that `canTurn` allows.
local function look(
	records: { Record },
	biome: string,
	canTurn: (record: Record) -> boolean
): ({ Record }, { Record })
	local all: { Record }, able: { Record } = {}, {}
	for _, record in records do
		if counts(record, biome) then
			table.insert(all, record)
			if record.mutation == nil and canTurn(record) then
				table.insert(able, record)
			end
		end
	end
	return all, able
end

-- The one of `able` that `roll` picks; nil without any.
local function pick(able: { Record }, roll: number): Record?
	return able[math.min(math.floor(roll * #able) + 1, #able)]
end

-- Returns the beast of `records` that turns next in `biome`, of those `canTurn` allows, as `roll` picks it; nil once
-- it has its share, or without any.
function HourTurnRules.next(
	records: { Record },
	biome: string,
	roll: number,
	canTurn: (record: Record) -> boolean
): Record?
	local all, able = look(records, biome, canTurn)
	local mutated = 0
	for _, record in all do
		mutated += if record.mutation then 1 else 0
	end
	return if mutated >= math.ceil(#all * SHARE) then nil else pick(able, roll)
end

-- The same for a Golden Moon, that turned `moonlit`, each with its biome: nil once it turned the number of `biome`
-- (Config/Night.MoonTurns), however many have a mutation of their own and whoever took those it turned.
function HourTurnRules.nextMoonlit(
	records: { Record },
	biome: string,
	roll: number,
	canTurn: (record: Record) -> boolean,
	moonlit: { [string]: string }
): Record?
	local _, able = look(records, biome, canTurn)
	local turned = 0
	for _, where in moonlit do
		turned += if where == biome then 1 else 0
	end
	local most = Night.MoonTurns[table.find(WorldLayout.biomes(), biome) or 0] or 0
	return if turned >= most then nil else pick(able, roll)
end

-- Returns what a beast turns into for `roll`: each mutation as often as among those that are born with one.
function HourTurnRules.mutationFor(roll: number): Beast.Mutation
	-- A roll of exactly 1 is the most common one.
	return SpawnRules.mutationFor(roll, 1 / USUAL) or Beast.Mutations[1]
end

return HourTurnRules
