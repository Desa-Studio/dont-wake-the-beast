--!strict
-- StarRules: when a star falls, on which beast and what it turns it into (spec 007, J4), from rolls
-- between 0 and 1 the caller makes.
local Night = require(script.Parent.Parent.Config.Night)
local Config = require(script.Parent.Parent.Config.Wonders)
local Beast = require(script.Parent.Parent.Types.Beast)
local BeastRegistry = require(script.Parent.BeastRegistry)
local NightRules = require(script.Parent.NightRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Record = Beast.Record
-- Whether somebody is capturing the beast with that id.
type IsHeld = (beastId: string) -> boolean

local STAR = Config.Star

local StarRules = {}

-- Returns when the first star after `now` falls, both on the clock all servers share.
function StarRules.nextFall(now: number): number
	local index = math.floor(now / Night.EverySeconds)
	index -= index % STAR.EveryNights
	while true do
		local _, dawn = NightRules.spanOf(index)
		local fall = dawn + Night.DawnSeconds + STAR.WarnSeconds
		if fall > now then
			return fall
		end
		index += STAR.EveryNights
	end
end

-- Returns what a star turns its beast into for `roll`: the rarest first, each below the sum of its
-- chance and those of the rarer ones.
function StarRules.mutationFor(roll: number): Beast.Mutation
	local below = 0
	for index = #Beast.Mutations, 1, -1 do
		local mutation = Beast.Mutations[index]
		below += STAR.Chances[mutation]
		if roll < below then
			return mutation
		end
	end
	-- A roll of exactly 1 is the most common one.
	return Beast.Mutations[1]
end

-- Whether a star may fall on `record`: asleep, without a mutation, not a Legendary, nobody's
-- yet and not the first beast of a new player, which would draw everybody to it.
function StarRules.canFall(record: Record, isHeld: IsHeld): boolean
	return record.state == "Sleeping"
		and record.mutation == nil
		and record.laidFor == nil
		and BeastRegistry.get(record.species).rarity ~= "Legendary"
		and not isHeld(record.id)
end

-- The beasts of `records` a star may fall on, by biome.
local function byBiome(records: { Record }, isHeld: IsHeld): { [string]: { Record } }
	local found: { [string]: { Record } } = {}
	for _, record in records do
		if StarRules.canFall(record, isHeld) then
			local biome = BeastRegistry.get(record.species).biome
			found[biome] = found[biome] or {}
			table.insert(found[biome], record)
		end
	end
	return found
end

-- Returns the beast of `records` the next star falls on, or nil without any. `open` is the biomes open
-- to each player: each one counts the same, shared among theirs, so it falls where most can go.
-- `biomeRoll` picks the biome and `beastRoll` the beast.
function StarRules.pick(
	records: { Record },
	open: { { string } },
	biomeRoll: number,
	beastRoll: number,
	isHeld: IsHeld
): Record?
	local found = byBiome(records, isHeld)
	local weights: { [string]: number } = {}
	local total = 0
	for _, biomes in open do
		for _, biome in biomes do
			if found[biome] then
				weights[biome] = (weights[biome] or 0) + 1 / #biomes
				total += 1 / #biomes
			end
		end
	end
	local left = biomeRoll * total
	local chosen: { Record } = {}
	for _, biome in WorldLayout.biomes() do
		local weight = weights[biome]
		if weight and left >= 0 then
			chosen = found[biome]
			left -= weight
		end
	end
	-- Without any, there is no first one either.
	return chosen[math.min(math.floor(beastRoll * #chosen) + 1, #chosen)]
end

-- Returns the beast of `biome` nearest to `point` a star may fall on, or nil without any.
function StarRules.nearest(
	records: { Record },
	biome: string,
	point: WorldLayout.Point,
	isHeld: IsHeld
): Record?
	local nearest, best = nil :: Record?, math.huge
	for _, record in byBiome(records, isHeld)[biome] or {} do
		local at = record.position
		local distance = (at.X - point.x) ^ 2 + (at.Z - point.z) ^ 2
		if distance < best then
			nearest, best = record, distance
		end
	end
	return nearest
end

return StarRules
