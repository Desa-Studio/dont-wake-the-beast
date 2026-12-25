--!strict
-- DreamRules: which beasts of a pen may sleep in the Dream Bed, for how long, and how big they wake up (spec
-- 010, P). A beast sleeps while its entry has the hour it wakes up at, `wakesAt`.
local Dreams = require(script.Parent.Parent.Config.Dreams)
local Beast = require(script.Parent.Parent.Types.Beast)
local Economy = require(script.Parent.Parent.Types.Economy)
local BeastRegistry = require(script.Parent.BeastRegistry)

type PenEntry = Economy.PenEntry

local SECONDS = Dreams.Seconds

local DreamRules = {}

-- How long the next dream of a player lasts, when `done` of theirs ended already.
function DreamRules.seconds(done: number): number
	return SECONDS[math.clamp(done + 1, 1, #SECONDS)]
end

-- Whether a beast like `entry` wakes up any bigger: a big one is as big as they get, and a Legendary is always
-- normal (decision D96).
function DreamRules.canGrow(entry: PenEntry): boolean
	return entry.size ~= "Large" and BeastRegistry.get(entry.species).rarity ~= "Legendary"
end

-- Whether any beast of `pen` would.
function DreamRules.anyGrows(pen: { PenEntry }): boolean
	for _, entry in pen do
		if DreamRules.canGrow(entry) then
			return true
		end
	end
	return false
end

-- `entry` out of the bed, as it went in.
function DreamRules.awake(entry: PenEntry): PenEntry
	return { species = entry.species, mutation = entry.mutation, size = entry.size }
end

-- `entry` in the bed until `wakesAt`.
function DreamRules.asleep(entry: PenEntry, wakesAt: number): PenEntry
	return {
		species = entry.species,
		mutation = entry.mutation,
		size = entry.size,
		wakesAt = wakesAt,
	}
end

-- `entry` out of the bed once its dream is over, one size bigger.
function DreamRules.grown(entry: PenEntry): PenEntry
	local size: Beast.Size? = if entry.size == "Small" then nil else "Large"
	return { species = entry.species, mutation = entry.mutation, size = size }
end

-- `entry`, which has just grown, as it went to bed.
function DreamRules.before(entry: PenEntry): PenEntry
	local size: Beast.Size? = if entry.size == "Large" then nil else "Small"
	return { species = entry.species, mutation = entry.mutation, size = size }
end

-- How long is left until `wakesAt`, at `now` on the same clock.
function DreamRules.left(wakesAt: number, now: number): number
	return math.max(0, wakesAt - now)
end

-- The place in `pen` of the beast in the bed, or nil when it is empty.
function DreamRules.sleeper(pen: { PenEntry }): number?
	for index, entry in pen do
		if entry.wakesAt then
			return index
		end
	end
	return nil
end

return DreamRules
