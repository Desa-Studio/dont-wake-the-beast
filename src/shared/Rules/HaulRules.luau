--!strict
-- HaulRules: the mark over a sleeping beast for a player who may already carry others: how that beast
-- gets home alone and how everything gets there with it on board (decision D124). The way home is walked
-- with the rules the server uses: the weight of all of them with their sizes, the drain of each bar,
-- faster while one is awake, the pace of a restless load, what the awake ones take from the cage, the
-- potholes a straight walk meets and the Calms that are left. Rams, mud and Sprint do not count.
local Biomes = require(script.Parent.Parent.Config.Biomes)
local Movement = require(script.Parent.Parent.Config.Movement)
local Trip = require(script.Parent.Parent.Config.Trip)
local Beast = require(script.Parent.Parent.Types.Beast)
local BeastRegistry = require(script.Parent.BeastRegistry)
local CartRules = require(script.Parent.CartRules)
local HazardRules = require(script.Parent.HazardRules)
local MovementRules = require(script.Parent.MovementRules)
local SizeRules = require(script.Parent.SizeRules)
local SleepRules = require(script.Parent.SleepRules)
local SpawnRules = require(script.Parent.SpawnRules)
local WakeRules = require(script.Parent.WakeRules)
local WorldLayout = require(script.Parent.WorldLayout)

type Point = WorldLayout.Point
type Indicator = MovementRules.Indicator

-- One beast on board and what its sleep bar holds now.
export type Rider = { read species: string, read size: Beast.Size?, read sleep: number }
-- The player and what they carry: where home is, the Calm charges left, what the cage of the cart
-- holds (0 without one), and the shares that Soft Grip and Suspension take off the drain and the bumps.
export type Haul = {
	read home: Point,
	read speed: number,
	read inCart: boolean,
	read riders: { Rider },
	read calms: number,
	read cage: number,
	read softGrip: number,
	read suspension: number,
}
-- The beast the mark is over.
export type Find = { read species: string, read size: Beast.Size?, read at: Point }

-- A row of potholes: how deep in the world it is, and how likely a straight walk steps in one of them.
type Row = { read z: number, read chance: number }

local ROWS: { Row } = {}
for _, biome in WorldLayout.biomes() do
	local holes = Biomes[biome].Potholes
	for _, z in SpawnRules.potholeRows(biome) do
		table.insert(ROWS, { z = z, chance = holes.Width / (holes.Width + holes.Gap) })
	end
end
table.freeze(ROWS)

-- What is on board of who carries nothing.
local NOBODY: { Rider } = {}
table.freeze(NOBODY)

local HaulRules = {}

-- What `weight` counts for the player of `haul`: less in a cart.
local function loadOf(haul: Haul, weight: number): number
	return if haul.inCart then CartRules.loadWeight(weight) else weight
end

local function distanceOf(haul: Haul, find: Find): number
	return math.sqrt((find.at.x - haul.home.x) ^ 2 + (find.at.z - haul.home.z) ^ 2)
end

-- How many potholes a straight walk home from `z` steps in, on average.
function HaulRules.potholesFrom(z: number): number
	local count = 0
	for _, row in ROWS do
		if row.z > z then
			count += row.chance
		end
	end
	return count
end

-- The studs per second that the player of `haul` walks now with all they carry.
function HaulRules.pace(haul: Haul, sprinting: boolean): number
	local weight, restless = 0, false
	for _, rider in haul.riders do
		weight += SizeRules.weight(rider.species, rider.size)
		restless = restless or rider.sleep <= Trip.RestlessAt
	end
	return Movement.BaseWalkSpeed
		* MovementRules.walkFactor({
			speed = haul.speed,
			weight = loadOf(haul, weight),
			sprinting = sprinting,
			restless = restless,
		})
end

-- One beast on the way home: what its bar holds, what it loses each second while all of them sleep and
-- what it takes from the cage each second once awake.
type Bar = { value: number, read drain: number, read damage: number }
-- Everything on the way home: the bars, what `load` they make, the studs that are left, what the
-- potholes take from each bar per stud, and the Calms and the cage that are left.
type Way = {
	read haul: Haul,
	read bars: { Bar },
	read load: number,
	read bumps: number,
	left: number,
	calms: number,
	cage: number,
}

local function barFor(haul: Haul, id: string, value: number): Bar
	local beast = BeastRegistry.get(id)
	local drain = SleepRules.rateFor(beast.sleepDrain, haul.softGrip)
	return { value = math.max(0, value), drain = drain, damage = beast.cageDamage }
end

-- The one of `bars` that a Calm raises, as for its player (WakeRules.turnOf).
local function calmedOf(bars: { Bar }): Bar
	local best, least = bars[1], math.huge
	for _, bar in bars do
		local turn = WakeRules.turnOf(bar.value, bar.value / bar.drain)
		if turn < least then
			best, least = bar, turn
		end
	end
	return best
end

-- The one of `bars` that holds the least, how many beasts are awake and what they take from the cage.
local function stateOf(bars: { Bar }): (Bar, number, number)
	local low, awake, damage = bars[1], 0, 0
	for _, bar in bars do
		if bar.value < low.value then
			low = bar
		end
		if bar.value <= 0 then
			awake += 1
			damage += bar.damage
		end
	end
	return low, awake, damage
end

-- Has `bars`, those on board, wait while the player captures one more, and returns what is left of
-- `cage`: as on the way, the others drain faster from the moment one is awake, and it hits the cage.
local function waitForCapture(bars: { Bar }, cage: number): number
	local left = Trip.CaptureHoldSeconds
	while left > 0 do
		local _, awake, damage = stateOf(bars)
		local factor, seconds = CartRules.drainFactor(awake), left
		for _, bar in bars do
			if bar.value > 0 then
				seconds = math.min(seconds, bar.value / (bar.drain * factor))
			end
		end
		for _, bar in bars do
			local value = bar.value - bar.drain * factor * seconds
			-- One that woke up stays at 0: a hair over it would never end.
			bar.value = if value < 1e-6 then 0 else value
		end
		cage -= damage * seconds
		left -= seconds
	end
	return cage
end

-- The way home with the riders of `haul` and `find` on board.
local function wayOf(haul: Haul, find: Find): Way
	local weight, bars = SizeRules.weight(find.species, find.size), {}
	for _, rider in haul.riders do
		weight += SizeRules.weight(rider.species, rider.size)
		table.insert(bars, barFor(haul, rider.species, rider.sleep))
	end
	local cage = waitForCapture(bars, haul.cage)
	table.insert(bars, barFor(haul, find.species, Trip.SleepMax))
	local left = distanceOf(haul, find)
	local bumps = HaulRules.potholesFrom(find.at.z)
		* HazardRules.loss("pothole", false, haul.suspension)
	return {
		haul = haul,
		bars = bars,
		load = loadOf(haul, weight),
		bumps = bumps / math.max(left, 1),
		left = left,
		calms = haul.calms,
		cage = cage,
	}
end

-- Walks `way` on until it is home or something changes: a bar gets down to RestlessAt, and all go
-- slower, or to 0, and that beast wakes up. In between, everything changes at the same pace.
local function advance(way: Way, restless: boolean, awake: number, damage: number)
	local pace = Movement.BaseWalkSpeed
		* MovementRules.walkFactor({
			speed = way.haul.speed,
			weight = way.load,
			sprinting = false,
			restless = restless,
		})
	local factor, toHome = CartRules.drainFactor(awake), way.left / pace
	local seconds = toHome
	local function lossOf(bar: Bar): number
		return bar.drain * factor + way.bumps * pace
	end
	local function floorOf(bar: Bar): number
		return if bar.value > Trip.RestlessAt then Trip.RestlessAt else 0
	end
	for _, bar in way.bars do
		if bar.value > 0 then
			seconds = math.min(seconds, (bar.value - floorOf(bar)) / lossOf(bar))
		end
	end
	for _, bar in way.bars do
		local floor, value = floorOf(bar), bar.value - lossOf(bar) * seconds
		-- One that got to its floor stays exactly there: a hair above it would never end.
		bar.value = if value - floor < 1e-6 then floor else value
	end
	way.left = if seconds == toHome then 0 else way.left - seconds * pace
	way.cage -= damage * seconds
end

-- How everything on `way` gets home when the player uses a Calm whenever the bar it raises gets
-- down to RestlessAt: reach when none wakes up, tight when one does but the cage holds, heavy when it
-- breaks. Without a cart nothing holds one that wakes up.
local function walkHome(way: Way): Indicator
	local wokeUp = false
	while way.left > 0 do
		local low, awake, damage = stateOf(way.bars)
		wokeUp = wokeUp or awake > 0
		local calmed = calmedOf(way.bars)
		if calmed.value <= Trip.RestlessAt and way.calms > 0 then
			way.calms -= 1
			way.cage -= damage * Trip.CalmSeconds
			calmed.value = math.min(Trip.SleepMax, calmed.value + Trip.CalmGain)
		else
			advance(way, low.value <= Trip.RestlessAt, awake, damage)
		end
		if damage > 0 and way.cage <= 0 then
			return "heavy"
		end
	end
	return if wokeUp then "tight" else "reach"
end

-- The mark of `find` alone: Easy only without a Calm. One that does not get home so is risky while the Calms
-- that are left, or the cage once it wakes up, bring it there (spec 012, AY). Who is on board does not count.
function HaulRules.alone(haul: Haul, find: Find): Indicator
	local plain = MovementRules.indicator(
		haul.speed,
		loadOf(haul, SizeRules.weight(find.species, find.size)),
		BeastRegistry.get(find.species).sleepDrain,
		distanceOf(haul, find)
	)
	if plain ~= "heavy" then
		return plain
	end
	local empty: Haul = table.clone(haul) :: any -- Reason: the same haul with nobody on board.
	(empty :: any).riders = NOBODY
	return if walkHome(wayOf(empty, find)) == "heavy" then "heavy" else "tight"
end

-- The mark the player of `haul` sees over `find`: the worse of how it gets home alone and how all of them do
-- with it on board. `known` is what HaulRules.alone says of it, for who has it already (UI/OwnMarks).
function HaulRules.mark(haul: Haul, find: Find, known: Indicator?): Indicator
	local alone = known or HaulRules.alone(haul, find)
	if #haul.riders == 0 or alone == "heavy" then
		return alone
	end
	local together = walkHome(wayOf(haul, find))
	return if together == "reach" then alone else together
end

-- Whether the game may send the player of `haul` for `find`: a goal or an arrow. The mark says what can be done;
-- this, what somebody does who stops only once the screen says so. What is Easy will do: it takes no Calm, and
-- potholes can be walked round. Anything else has to get home, or the cage to hold, with the potholes and a way
-- somewhat longer.
function HaulRules.isWorthSending(haul: Haul, find: Find): boolean
	local says = HaulRules.mark(haul, find)
	if says ~= "tight" then
		return says == "reach"
	end
	local home, factor = haul.home, Trip.SendWayFactor
	local at = {
		x = home.x + (find.at.x - home.x) * factor,
		z = home.z + (find.at.z - home.z) * factor,
	}
	return walkHome(wayOf(haul, { species = find.species, size = find.size, at = at })) ~= "heavy"
end

return HaulRules
