--!strict
-- SightSim: the beasts that sleep on the map of a simulated player who picks the best one in sight (spec 012, AS),
-- built on the real rules: each keeps its mutation until it is taken, its spot is empty for RespawnSeconds and those
-- asleep as a Golden Hour begins or a Golden Moon falls turn by HourTurnRules, all at once, which is the most the server
-- gives; the moon's turn back as it ends.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local HourTurnRules = require(ReplicatedStorage.Shared.Rules.HourTurnRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local SimState = require(script.Parent.SimState)

type State = SimState.State
type Sight = SimState.Sight

local SightSim = {}

local function anyone(): boolean
	return true
end

-- What the beasts born when the clock of the nights says `clock` have their chances multiplied by.
local function factorAt(state: State, clock: number): number
	return if state.world.nights then NightRules.mutationFactor(clock, state.world.hour) else 1
end

-- The map as the player enters a server that was open for long.
local function fill(state: State): Sight
	local records: { Beast.Record } = {}
	for _, biome in state.world.biomes do
		for _, band in Biomes[biome].Species do
			for index = 1, band.count do
				local record: Beast.Record = {
					id = `{band.species}-{index}`,
					species = band.species,
					mutation = SpawnRules.rollMutation(state.rng, 1),
					state = "Sleeping",
					position = Vector3.zero,
				}
				table.insert(records, record)
			end
		end
	end
	return { records = records, bornAt = {}, hasTurned = false, night = 0, moonlit = {} }
end

-- Fills every spot whose time came by `clock`, each with the odds of that time.
local function bear(state: State, sight: Sight, clock: number)
	for _, record in sight.records do
		local at = sight.bornAt[record.id]
		if at and at <= clock then
			sight.bornAt[record.id] = nil
			sight.moonlit[record.id] = nil
			record.state = "Sleeping"
			record.mutation = SpawnRules.rollMutation(state.rng, factorAt(state, at))
		end
	end
end

-- Turns those that slept as the hour began, once.
local function turn(state: State, sight: Sight)
	local clock = SimState.nightClock(state)
	local isOn = state.world.hour == true and GoldenHourRules.phaseAt(clock) == "On"
	if not isOn or sight.hasTurned then
		return
	end
	sight.hasTurned = true
	bear(state, sight, (GoldenHourRules.spanOf(clock)))
	for _, biome in state.world.biomes do
		while true do
			local record = HourTurnRules.next(sight.records, biome, state.rng:NextNumber(), anyone)
			if record == nil then
				break
			end
			record.mutation = HourTurnRules.mutationFor(state.rng:NextNumber())
		end
	end
end

-- Turns those that slept as a Golden Moon fell, once for each, and back once the next night is no other one.
local function turnGolden(state: State, sight: Sight)
	local clock = SimState.nightClock(state)
	local night = math.floor(clock / Night.EverySeconds)
	local isHour = state.world.hour == true and GoldenHourRules.phaseAt(clock) == "On"
	if not state.world.nights or isHour or sight.night == night then
		return
	end
	sight.night = night
	bear(state, sight, night * Night.EverySeconds)
	if NightRules.moonOf(clock) == nil then
		for _, record in sight.records do
			if sight.moonlit[record.id] and record.state == "Sleeping" then
				record.mutation = nil
			end
		end
		table.clear(sight.moonlit)
		return
	end
	for _, record in sight.records do
		if record.state ~= "Sleeping" then
			sight.moonlit[record.id] = nil
		end
	end
	for _, biome in state.world.biomes do
		while true do
			local roll, moonlit = state.rng:NextNumber(), sight.moonlit
			local record = HourTurnRules.nextMoonlit(sight.records, biome, roll, anyone, moonlit)
			if record == nil then
				break
			end
			record.mutation = "Golden"
			sight.moonlit[record.id] = biome
		end
	end
end

-- The map of `state` as it is now.
local function look(state: State): Sight
	local sight = state.sight or fill(state)
	state.sight = sight
	turn(state, sight)
	turnGolden(state, sight)
	bear(state, sight, SimState.nightClock(state))
	return sight
end

-- How many times its coins `record` gives.
local function timesOf(record: Beast.Record): number
	return if record.mutation then Mutations[record.mutation].Coins else 1
end

-- The beast of `species` that sleeps with the best mutation, or nil when none sleeps.
local function bestOf(state: State, species: string): Beast.Record?
	local best: Beast.Record? = nil
	for _, record in look(state).records do
		if record.species == species and record.state == "Sleeping" then
			if best == nil or timesOf(record) > timesOf(best) then
				best = record
			end
		end
	end
	return best
end

-- How many times its coins the best beast of `species` in sight gives; 0 when none sleeps.
function SightSim.times(state: State, species: string): number
	local best = bestOf(state, species)
	return if best then timesOf(best) else 0
end

-- Takes the best beast of `species` in sight and returns its mutation.
function SightSim.take(state: State, species: string): Beast.Mutation?
	local best = bestOf(state, species)
	if best == nil then
		return nil
	end
	best.state = "Carried"
	local clock = SimState.nightClock(state) + Trip.RespawnSeconds
	-- Nothing is born at night.
	local _, dawn = NightRules.spanOf(math.floor(clock / Night.EverySeconds))
	look(state).bornAt[best.id] = if NightRules.isAsleep(clock) then dawn else clock
	return best.mutation
end

return SightSim
