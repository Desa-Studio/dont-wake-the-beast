--!strict
-- NightRules: which night it is, which moment of it and what it brings, from the clock of the servers
-- alone, so that every server and every client has the same one without telling each other (spec 007, J1).
local Config = require(script.Parent.Parent.Config.Night)

export type Kind = "Normal" | "Golden" | "Long"
-- Warning: about to fall. Falling: the dark sweeps the map; it is night already. Deep: the rest of the
-- night. Dawn: the light comes back; the new beasts are out since its first instant.
export type Phase = "Day" | "Warning" | "Falling" | "Deep" | "Dawn"

export type Moment = {
	-- The number of the night this instant belongs to: the one that is, the one whose dawn is, or the
	-- next one.
	read index: number,
	read kind: Kind,
	read phase: Phase,
	-- How much of the phase went by, from 0 to 1.
	read share: number,
	-- When that night starts and when it ends, which is when the new beasts come.
	read startsAt: number,
	read endsAt: number,
}

-- The nights from one Legendary to the one after the next.
local CYCLE = Config.LegendaryEvery[1] + Config.LegendaryEvery[2]
-- The first rolls of generators seeded with numbers in a row look alike: these are thrown away.
local THROWN_ROLLS = 3

local NightRules = {}

-- Returns whether the night `index` ends with a Legendary: 2 and 3 nights after the last one, in turns.
function NightRules.bringsLegendary(index: number): boolean
	local turn = index % CYCLE
	return turn == 0 or turn == Config.LegendaryEvery[1]
end

-- Returns what the night `index` brings. One with a Legendary is never a Long Nap, which would move the
-- Legendary: the others make up for it, so that LongChance is the share of all of them.
function NightRules.kindOf(index: number): Kind
	local rng = Random.new(index)
	for _ = 1, THROWN_ROLLS do
		rng:NextNumber()
	end
	local roll = rng:NextNumber()
	if roll < Config.GoldenChance then
		return "Golden"
	end
	local able = CYCLE - #Config.LegendaryEvery
	local long = Config.LongChance * CYCLE / able
	if not NightRules.bringsLegendary(index) and roll < Config.GoldenChance + long then
		return "Long"
	end
	return "Normal"
end

-- Returns when the night `index` starts and when it ends.
function NightRules.spanOf(index: number): (number, number)
	local startsAt = index * Config.EverySeconds
	local isLong = NightRules.kindOf(index) == "Long"
	return startsAt, startsAt + if isLong then Config.LongSeconds else Config.LastsSeconds
end

-- The phase at `now` of the night from `startsAt` to `endsAt`, and when that phase began and ends.
local function phaseAt(now: number, startsAt: number, endsAt: number): (Phase, number, number)
	local warnsAt, darkAt = startsAt - Config.WarnSeconds, startsAt + Config.FallSeconds
	if now < warnsAt then
		return "Day", startsAt - Config.EverySeconds, warnsAt
	elseif now < startsAt then
		return "Warning", warnsAt, startsAt
	elseif now < darkAt then
		return "Falling", startsAt, darkAt
	elseif now < endsAt then
		return "Deep", darkAt, endsAt
	end
	return "Dawn", endsAt, endsAt + Config.DawnSeconds
end

-- Returns the moment of the night at `now`, in seconds of the clock of the servers.
function NightRules.at(now: number): Moment
	local index = math.floor(now / Config.EverySeconds)
	local startsAt, endsAt = NightRules.spanOf(index)
	if now >= endsAt + Config.DawnSeconds then
		index += 1
		startsAt, endsAt = NightRules.spanOf(index)
	end
	local phase, from, to = phaseAt(now, startsAt, endsAt)
	return table.freeze({
		index = index,
		kind = NightRules.kindOf(index),
		phase = phase,
		share = (now - from) / (to - from),
		startsAt = startsAt,
		endsAt = endsAt,
	})
end

-- Returns whether it is night at `now`: no beast wakes up by itself.
function NightRules.isAsleep(now: number): boolean
	local startsAt, endsAt = NightRules.spanOf(math.floor(now / Config.EverySeconds))
	return now >= startsAt and now < endsAt
end

-- Returns when the first dawn after `now` that brings a Legendary is.
function NightRules.nextLegendaryAt(now: number): number
	local index = math.floor(now / Config.EverySeconds)
	while true do
		local _, endsAt = NightRules.spanOf(index)
		if endsAt > now and NightRules.bringsLegendary(index) then
			return endsAt
		end
		index += 1
	end
end

-- Returns what the chance of each mutation of a beast born at `now` is multiplied by: GoldenFactor from
-- a Golden Moon to the next night, and 1 in any other.
function NightRules.mutationFactor(now: number): number
	local isGolden = NightRules.kindOf(math.floor(now / Config.EverySeconds)) == "Golden"
	return if isGolden then Config.GoldenFactor else 1
end

return NightRules
