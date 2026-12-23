--!strict
-- HaulRules: the mark over a sleeping beast for a player who may already carry others: how that beast
-- gets home alone and how everything gets there with it on board (decision D124). The way home costs
-- what the rules of the trip say: the weight of all of them with their sizes, the drain of each bar,
-- the potholes a straight walk meets and the Calms that are left. Rams, mud and Sprint do not count.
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

-- The mark of `find` alone.
local function markAlone(haul: Haul, find: Find): Indicator
	return MovementRules.indicator(
		haul.speed,
		loadOf(haul, SizeRules.weight(find.species, find.size)),
		BeastRegistry.get(find.species).sleepDrain,
		distanceOf(haul, find)
	)
end

-- How many seconds the way home takes with the riders of `haul` and `find` on board.
local function secondsHome(haul: Haul, find: Find): number
	local weight, restless = SizeRules.weight(find.species, find.size), false
	for _, rider in haul.riders do
		weight += SizeRules.weight(rider.species, rider.size)
		restless = restless or rider.sleep <= Trip.RestlessAt
	end
	local factor = MovementRules.walkFactor({
		speed = haul.speed,
		weight = loadOf(haul, weight),
		sprinting = false,
		restless = restless,
	})
	return distanceOf(haul, find) / (Movement.BaseWalkSpeed * factor)
end

-- What the bar of each beast would hold at home, `find` last: below 0, by how much it falls short.
local function barsAtHome(haul: Haul, find: Find): ({ number }, { string })
	local seconds = secondsHome(haul, find)
	local bumps = HaulRules.potholesFrom(find.at.z)
		* HazardRules.loss("pothole", false, haul.suspension)
	local bars: { number }, species: { string } = {}, {}
	local function add(id: string, sleep: number, waiting: number)
		local rate = SleepRules.rateFor(BeastRegistry.get(id).sleepDrain, haul.softGrip)
		table.insert(bars, sleep - rate * (seconds + waiting) - bumps)
		table.insert(species, id)
	end
	for _, rider in haul.riders do
		-- Those on board wait while the new one is captured.
		add(rider.species, rider.sleep, Trip.CaptureHoldSeconds)
	end
	add(find.species, Trip.SleepMax, 0)
	return bars, species
end

-- Spends `calms` on `bars`, each one on the lowest, while any falls short.
local function calm(bars: { number }, calms: number)
	for _ = 1, calms do
		local low = 1
		for index, bar in bars do
			if bar < bars[low] then
				low = index
			end
		end
		if bars[low] > 0 then
			return
		end
		bars[low] += Trip.CalmGain
	end
end

-- The mark of `find` together with the riders of `haul`: reach when the Calms keep them all asleep,
-- tight when one wakes up but the cage holds, heavy when it breaks. Without a cart nothing holds one
-- that wakes up.
local function markTogether(haul: Haul, find: Find): Indicator
	local bars, species = barsAtHome(haul, find)
	calm(bars, haul.calms)
	local damage, awake = 0, false
	for index, bar in bars do
		if bar <= 0 then
			awake = true
			local beast = BeastRegistry.get(species[index])
			local rate = SleepRules.rateFor(beast.sleepDrain, haul.softGrip)
			damage += -bar / rate * beast.cageDamage
		end
	end
	if not awake then
		return "reach"
	end
	return if haul.inCart and damage < haul.cage then "tight" else "heavy"
end

-- The mark the player of `haul` sees over `find`: the worse of how it gets home alone and how all of
-- them do with it on board.
function HaulRules.mark(haul: Haul, find: Find): Indicator
	local alone = markAlone(haul, find)
	if #haul.riders == 0 or alone == "heavy" then
		return alone
	end
	local together = markTogether(haul, find)
	return if together == "reach" then alone else together
end

return HaulRules
