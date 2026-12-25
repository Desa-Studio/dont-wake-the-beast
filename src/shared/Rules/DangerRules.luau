--!strict
-- DangerRules: how much is left in the bar of a beast when its player is told to stop and calm it (spec 011,
-- AI): enough for who takes ReactSeconds to do it, whatever potholes they step in meanwhile.
local Biomes = require(script.Parent.Parent.Config.Biomes)
local Config = require(script.Parent.Parent.Config.Danger)
local Trip = require(script.Parent.Parent.Config.Trip)
local SpawnRules = require(script.Parent.SpawnRules)
local WorldLayout = require(script.Parent.WorldLayout)

-- From the order until the bar stops: a Calm waits for its player to stand, and then nothing falls.
local ANSWER_SECONDS = Config.ReactSeconds + Trip.CalmSettleSeconds + Config.LagSeconds

-- How deep in the world the side of each row of potholes is that a player on the way home gets to first.
local ROWS: { number } = {}
for _, biome in WorldLayout.biomes() do
	for _, z in SpawnRules.potholeRows(biome) do
		table.insert(ROWS, z - Biomes[biome].Potholes.Depth / 2)
	end
end
table.freeze(ROWS)

local DangerRules = {}

DangerRules.AnswerSeconds = ANSWER_SECONDS

-- How many rows of potholes there are in the `studs` that follow `z` on the way home.
local function rowsIn(z: number, studs: number): number
	local count = 0
	for _, row in ROWS do
		if row >= z and row <= z + studs then
			count += 1
		end
	end
	return count
end

-- How many studs `from` is from `zone`, 0 in it.
function DangerRules.studsTo(from: WorldLayout.Point, zone: WorldLayout.Zone): number
	local x = math.max(math.abs(from.x - zone.center.x) - zone.size.x / 2, 0)
	local z = math.max(math.abs(from.z - zone.center.z) - zone.size.z / 2, 0)
	return math.sqrt(x * x + z * z)
end

-- Whether who goes from `from` to `zone`, where beasts are delivered, at `pace` studs per second gets there
-- before a Calm they were told of now would begin, with a bar of `value` that loses `rate` each second and
-- `bump` in each row of potholes.
function DangerRules.isAlmostHome(
	from: WorldLayout.Point,
	zone: WorldLayout.Zone,
	pace: number,
	value: number,
	rate: number,
	bump: number
): boolean
	local studs = DangerRules.studsTo(from, zone)
	local seconds = studs / pace
	return seconds <= ANSWER_SECONDS and value > rate * seconds + rowsIn(from.z, studs) * bump
end

-- How many rows of potholes a player at `z` who goes home at `pace` studs per second gets to before they stop.
function DangerRules.rowsWithin(z: number, pace: number): number
	return rowsIn(z, pace * Config.ReactSeconds)
end

-- How much a bar that loses `rate` each second holds when its player has to calm it, with `rows` of potholes
-- before they stop, each of which takes `bump`.
function DangerRules.calmAt(rate: number, bump: number, rows: number): number
	local needed = rate * ANSWER_SECONDS + rows * bump
	return math.max(rate * Config.Seconds, math.min(needed, Config.MostSleep))
end

return DangerRules
