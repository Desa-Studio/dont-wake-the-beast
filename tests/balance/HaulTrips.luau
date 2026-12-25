--!strict
-- HaulTrips: the trips past Swamp that the player of ProgressSim makes in a whole game, and what each
-- comes to when HaulSim plays it in several maps, with every hazard. Hauls.spec and Stages.spec ask it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local HaulPick = require(script.Parent.HaulPick)
local HaulSim = require(script.Parent.HaulSim)
local ProgressSim = require(script.Parent.ProgressSim)
local SimState = require(script.Parent.SimState)

export type Levels = { [Economy.UpgradeName]: number }
export type Outing = ProgressSim.Outing

-- What a set of trips came to: the share of them whose cart got home, the share of their beasts that
-- got there asleep, and the coins per second they brought for each minute they took.
export type Summary = { read arrived: number, read asleep: number, read worth: number }

-- How a set of trips is played: `levels` instead of the player's own, without Calm when `careless`, and
-- in how many maps, MAPS by default.
export type Way = { read levels: Levels?, read careless: boolean?, read maps: number? }

-- Every trip is played in the maps of these seeds, from the middle of the row and from one end.
local MAPS = 4
local PLOTS: { number } = { 4, 8 }
-- Past the ninth rebirth, for the trips with the fourth cart.
local GAME_SECONDS = 36000

local HaulTrips = {}

-- The game whose trips are tried: without the errands, which the simulated player is given for nothing
-- (ProgressSim) and which spare it some of the trips that these tests want to see.
local WORLD: SimState.World = table.clone(ProgressSim.FULL) :: any
(WORLD :: any).errands = false
local run = ProgressSim.run({
	seed = 2,
	plot = 4,
	seconds = GAME_SECONDS,
	trainPerTrip = 30,
	world = WORLD,
})

local function bySpeed(a: Outing, b: Outing): boolean
	return a.speed < b.speed
end

-- The trips to `biome` that began from `from` to `to`, one for each cart, Speed and upgrades the player
-- went there with, from the slowest player to the fastest.
local function tripsTo(biome: string, from: number, to: number): { Outing }
	local seen: { [string]: boolean }, trips: { Outing } = {}, {}
	for _, outing in run.outings do
		local levels = outing.levels
		local key = `{outing.slots} {outing.speed} {levels.Cage} {levels.Suspension}`
		local inTime = outing.at >= from and outing.at < to
		if inTime and outing.biome == biome and not seen[key] then
			seen[key] = true
			table.insert(trips, outing)
		end
	end
	table.sort(trips, bySpeed)
	return trips
end

-- Those to `biome` with the cart of `slots` slots.
function HaulTrips.with(slots: number, biome: string): { Outing }
	local trips: { Outing } = {}
	for _, outing in tripsTo(biome, 0, GAME_SECONDS) do
		if outing.slots == slots then
			table.insert(trips, outing)
		end
	end
	return trips
end

-- Those to `biome` of a player who has just opened it: until the next rebirth.
function HaulTrips.first(biome: string): { Outing }
	local opened = assert(run.biomeAt[biome], `the player never opens {biome}`)
	for _, at in ProgressSim.rebirthsAt(run.events) do
		if at > opened then
			return tripsTo(biome, opened, at)
		end
	end
	return tripsTo(biome, opened, GAME_SECONDS)
end

-- The player of `outing` as it sets out from `plot`, played as `way` says.
local function playerOf(outing: Outing, plot: number, way: Way): HaulPick.Player
	return {
		speed = outing.speed,
		levels = way.levels or outing.levels,
		slots = outing.slots,
		plot = plot,
		calms = not way.careless,
	}
end

-- Plays the trip of `outing` for `wish` as `way` says, in every map, from every plot.
-- Every cart sets out for as many beasts as `wish` says: fewer would be an easier trip.
function HaulTrips.play(outing: Outing, wish: HaulPick.Wish, way: Way?): Summary
	local how: Way = way or {}
	local trips, arrived, beasts, asleep, coins, seconds = 0, 0, 0, 0, 0, 0
	for seed = 1, how.maps or MAPS do
		for _, plot in PLOTS do
			local player = playerOf(outing, plot, how)
			local spawns = HaulPick.pick(player, seed, wish)
			assert(#spawns == wish.count, `only {#spawns} are reach at {outing.speed} of Speed`)
			local result = HaulSim.run(player, seed, spawns)
			trips += 1
			arrived += if result.arrived then 1 else 0
			beasts += result.beasts
			asleep += result.asleep
			coins += result.coinsPerSecond
			seconds += result.seconds
		end
	end
	return { arrived = arrived / trips, asleep = asleep / beasts, worth = coins * 60 / seconds }
end

-- Whether every map has, from every plot, as many beasts within reach as `wish` says.
function HaulTrips.canFill(outing: Outing, wish: HaulPick.Wish): boolean
	for seed = 1, MAPS do
		for _, plot in PLOTS do
			if #HaulPick.pick(playerOf(outing, plot, {}), seed, wish) < wish.count then
				return false
			end
		end
	end
	return true
end

-- A full cart of `outing` with the best of `biome`.
function HaulTrips.full(outing: Outing, biome: string): HaulPick.Wish
	return { biome = biome, count = outing.slots, rarest = "Epic" }
end

return HaulTrips
