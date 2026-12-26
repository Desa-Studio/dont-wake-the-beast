--!strict
-- NightRules: which night it is, which moment of it and what it brings, from the clock of the servers
-- alone, so that every server and every client has the same one without telling each other (spec 007, J1).
-- What takes `hasHour` asks whether the Golden Hour is switched on (spec 012, AS): the caller knows.
local GoldenHour = require(script.Parent.Parent.Config.GoldenHour)
local Config = require(script.Parent.Parent.Config.Night)
local Night = require(script.Parent.Parent.Types.Night)
local GoldenHourRules = require(script.Parent.GoldenHourRules)

export type Kind = Night.Kind
export type Phase = Night.Phase
export type Moment = Night.Moment

-- The nights from one Legendary to the one after the next.
local CYCLE = Config.LegendaryEvery[1] + Config.LegendaryEvery[2]
-- The first rolls of generators seeded with numbers in a row look alike: these are thrown away.
local THROWN_ROLLS = 3

-- What each night asked for brings. It is always the same, and every frame asks.
local kinds: { [number]: Kind } = {}

local NightRules = {}

-- Returns whether the night `index` ends with a Legendary: 2 and 3 nights after the last one, in turns.
function NightRules.bringsLegendary(index: number): boolean
	local turn = index % CYCLE
	return turn == 0 or turn == Config.LegendaryEvery[1]
end

-- Returns whether a stray comes to each biome with the dawn of the night `index`: every other one, those
-- after which no star falls (Rules/StarRules), and it is gone by the next.
function NightRules.bringsStray(index: number): boolean
	return index % Config.StrayEvery == Config.StrayEvery - 1
end

-- The first roll of the generator of `seed` that is worth anything.
local function rollOf(seed: number): number
	local rng = Random.new(seed)
	for _ = 1, THROWN_ROLLS do
		rng:NextNumber()
	end
	return rng:NextNumber()
end

-- Whether the night `index` is the Golden Moon of the GoldenEvery nights it goes with.
local function isMoon(index: number): boolean
	local every = Config.GoldenEvery
	return index % every == math.floor(rollOf(index // every) * every)
end

-- Rolls what the night `index` brings. One with a Legendary is never a Long Nap, which would move the
-- Legendary, nor is a Golden Moon: the others make up for them, so that LongChance is the share of all of them.
local function roll(index: number): Kind
	if isMoon(index) then
		return "Golden"
	end
	local able = (CYCLE - #Config.LegendaryEvery) / CYCLE * (1 - 1 / Config.GoldenEvery)
	if not NightRules.bringsLegendary(index) and rollOf(index) < Config.LongChance / able then
		return "Long"
	end
	return "Normal"
end

-- Returns what the night `index` brings. In a Golden Hour one that was to be normal is a Golden Moon; a Long Nap
-- stays, so that no dawn moves, nor what comes with it.
function NightRules.kindOf(index: number, hasHour: boolean?): Kind
	local kind = kinds[index] or roll(index)
	kinds[index] = kind
	return if hasHour and kind == "Normal" and GoldenHourRules.has(index) then "Golden" else kind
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
function NightRules.at(now: number, hasHour: boolean?): Moment
	local index = math.floor(now / Config.EverySeconds)
	local startsAt, endsAt = NightRules.spanOf(index)
	if now >= endsAt + Config.DawnSeconds then
		index += 1
		startsAt, endsAt = NightRules.spanOf(index)
	end
	local phase, from, to = phaseAt(now, startsAt, endsAt)
	return table.freeze({
		index = index,
		kind = NightRules.kindOf(index, hasHour),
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

-- Seconds into the phase of `moment`, one that takes `seconds`, and those the edge takes to cross the map.
local function sweep(moment: Moment, seconds: number): (number, number)
	return moment.share * seconds, seconds - Config.TurnSeconds
end

-- Returns where the edge of the dark, or of the light of the dawn, is at `moment`: from 0 at the plaza to 1
-- at the end of the map, or nil while there is none.
function NightRules.edge(moment: Moment): number?
	local seconds = if moment.phase == "Falling"
		then Config.FallSeconds
		elseif moment.phase == "Dawn" then Config.DawnSeconds
		else 0
	if seconds == 0 then
		return nil
	end
	local passed, crossing = sweep(moment, seconds)
	return if passed <= crossing then passed / crossing else nil
end

-- Returns how violet it is at `moment`, all over the map: from 0 to 1 over the warning, and 1 while the dark
-- goes over it.
function NightRules.dusk(moment: Moment): number
	local phase = moment.phase
	return if phase == "Warning" then moment.share elseif phase == "Falling" then 1 else 0
end

-- Returns how dark it is at `moment` in the place `along` the map, from 0 at the plaza to 1 at its end: 0
-- by day and in the warning, and 1 once the edge of the dark went by.
function NightRules.darkness(moment: Moment, along: number): number
	local phase = moment.phase
	if phase == "Deep" then
		return 1
	elseif phase == "Day" or phase == "Warning" then
		return 0
	end
	local isFalling = phase == "Falling"
	local passed, crossing =
		sweep(moment, if isFalling then Config.FallSeconds else Config.DawnSeconds)
	local turned = math.clamp((passed - along * crossing) / Config.TurnSeconds, 0, 1)
	return if isFalling then turned else 1 - turned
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

-- Returns the number of the night of the Golden Moon that counts at `now`, from the moment it falls to the next night;
-- nil in any other. That of a Golden Hour is none of these.
function NightRules.moonOf(now: number): number?
	local index = math.floor(now / Config.EverySeconds)
	return if NightRules.kindOf(index) == "Golden" then index else nil
end

-- Returns what the chance of each mutation of a beast born at `now` is multiplied by: GoldenFactor from
-- a Golden Moon to the next night, that of the Golden Hour all through it, and 1 in any other.
function NightRules.mutationFactor(now: number, hasHour: boolean?): number
	local index = math.floor(now / Config.EverySeconds)
	if hasHour and GoldenHourRules.has(index) then
		return GoldenHour.Factor
	end
	return if NightRules.moonOf(now) then Config.GoldenFactor else 1
end

return NightRules
