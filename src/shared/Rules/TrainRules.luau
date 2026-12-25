--!strict
-- TrainRules: what training is for (J3-T1 of spec 007): the Speed the next beast turns Easy with, or that of
-- the next rebirth when it is nearer. It asks HaulRules, which paints the mark over each beast, about the
-- farthest place the species sleeps in: from the Speed it says on, every normal one is Easy. A large one
-- weighs more and may take longer.
local Biomes = require(script.Parent.Parent.Config.Biomes)
local BeastRegistry = require(script.Parent.BeastRegistry)
local HaulRules = require(script.Parent.HaulRules)
local RebirthRules = require(script.Parent.RebirthRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Haul = HaulRules.Haul

-- What the player trains for: the Speed they need and the species that is Easy then; no species for the
-- next rebirth.
export type Target = { read species: string?, read need: number }
-- What `needFor` says of a species for the player who trains.
export type NeedOf = (species: string) -> number?

-- No Speed over this one is ever a goal: about twice that of the last rebirth.
local MOST_SPEED = 2 ^ 21

-- Nobody trains with a beast in their arms or their cart.
local NOBODY: { HaulRules.Rider } = {}
table.freeze(NOBODY)

local TrainRules = {}

-- The two farthest corners of where `species` sleeps, or none for one without a place of its own, as a
-- Legendary.
local function farthest(species: string): { WorldLayout.Point }
	local biome = BeastRegistry.get(species).biome
	local config, strip = Biomes[biome], WorldLayout.biome(biome)
	for _, band in config.Species do
		if band.species == species then
			local half = strip.width / 2 - config.EdgeMargin
			local z = -(strip.start + band.to * strip.length)
			return { { x = -half, z = z }, { x = half, z = z } }
		end
	end
	return {}
end

-- Whether a normal `species` at every one of `places` is Easy for the player of `haul` with `speed`.
local function isEasy(
	haul: Haul,
	speed: number,
	species: string,
	places: { WorldLayout.Point }
): boolean
	local faster: Haul = table.clone(haul) :: any -- Reason: the same haul with another Speed.
	(faster :: any).speed = speed;
	(faster :: any).riders = NOBODY
	for _, at in places do
		if HaulRules.mark(faster, { species = species, at = at }) ~= "reach" then
			return false
		end
	end
	return true
end

-- The least whole Speed that `species` is Easy with for the player of `haul`, wherever it sleeps; nil for
-- one without a place of its own or that no Speed makes Easy.
function TrainRules.needFor(haul: Haul, species: string): number?
	local places = farthest(species)
	if #places == 0 or not isEasy(haul, MOST_SPEED, species, places) then
		return nil
	end
	-- The more Speed the easier: `low` is never enough and `high` always is.
	local low, high = -1, MOST_SPEED
	while high - low > 1 do
		local middle = (low + high) // 2
		if isEasy(haul, middle, species, places) then
			high = middle
		else
			low = middle
		end
	end
	return high
end

-- The Speed that the next rebirth asks a player with `speed` and `rebirths` done for; nil once they have it or
-- have done them all.
function TrainRules.rebirth(speed: number, rebirths: number): Target?
	local step = RebirthRules.next(rebirths)
	return if step and speed < step.Speed then { species = nil, need = step.Speed } else nil
end

-- What a player with `speed`, `biomes` open and `rebirths` done trains for: the nearest Speed they do not
-- have yet that changes something; nil when none does. `needOf` says what each species needs: needFor, or
-- what it said before, since looking for all of them takes a while.
function TrainRules.next(
	speed: number,
	biomes: { string },
	rebirths: number,
	needOf: NeedOf
): Target?
	local best = TrainRules.rebirth(speed, rebirths)
	for _, biome in biomes do
		for _, species in BeastRegistry.inBiome(biome) do
			local need = needOf(species.id)
			if need and speed < need and (best == nil or need < best.need) then
				best = { species = species.id, need = need }
			end
		end
	end
	return best
end

return TrainRules
