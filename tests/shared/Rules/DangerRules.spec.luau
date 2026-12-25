--!strict
-- Tests for DangerRules: who is told to stop, takes 2 s to do it and steps in every pothole they meet
-- meanwhile still has a beast asleep to calm (spec 011, AI).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Danger)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local DangerRules = require(ReplicatedStorage.Shared.Rules.DangerRules)
local HazardRules = require(ReplicatedStorage.Shared.Rules.HazardRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local SEED = 7
local HOLE = HazardRules.loss("pothole", false, 0)
-- The drains of the fastest species and of the slowest, and a pace of a new player and of a trained one.
local DRAINS = { 0.7, 1.8, 2.4, 3.2 }
local PACES = { 14, 24, 48 }

-- How many potholes of `biome` somebody at `x` who goes home from `z` steps in, in `studs`.
local function stepped(biome: string, x: number, z: number, studs: number): number
	local count = 0
	for _, hole in SpawnRules.potholes(SEED, biome) do
		local near = hole.center.z - hole.size.z / 2
		if near >= z and near <= z + studs and math.abs(hole.center.x - x) <= hole.size.x / 2 then
			count += 1
		end
	end
	return count
end

describe("DangerRules.calmAt", function()
	it("leaves time to react and to stop, whatever they step in on every way home", function()
		local least = math.huge
		for _, biome in WorldLayout.biomes() do
			local strip = WorldLayout.biome(biome)
			for z = -(strip.start + strip.length), -strip.start, 7 do
				for _, pace in PACES do
					for _, drain in DRAINS do
						local bar = DangerRules.calmAt(drain, HOLE, DangerRules.rowsWithin(z, pace))
						if bar < Config.MostSleep then
							local lost = HOLE * stepped(biome, 3, z, pace * Config.ReactSeconds)
							local seconds = Config.ReactSeconds + Trip.CalmSettleSeconds
							least = math.min(least, bar - lost - drain * seconds)
						end
					end
				end
			end
		end
		expect(least).toBeGreaterThan(0)
	end)

	it("is never over half a bar, nor under what it was with nothing ahead", function()
		expect(DangerRules.calmAt(2.4, HOLE, 8)).toBe(Config.MostSleep)
		expect(DangerRules.calmAt(2.4, HOLE, 0)).toBe(2.4 * Config.Seconds)
	end)
end)

describe("DangerRules.rowsWithin", function()
	it(
		"counts only the rows between the player and home that they reach while they react",
		function()
			local rows = SpawnRules.potholeRows("Meadow")
			local far = rows[#rows]
			expect(DangerRules.rowsWithin(far - 3, 1)).toBe(1)
			expect(DangerRules.rowsWithin(far - 3, 200)).toBe(#rows)
			expect(DangerRules.rowsWithin(far - 100, 10)).toBe(0)
			expect(DangerRules.rowsWithin(rows[1] + 1, 48)).toBe(0)
		end
	)
end)

describe("DangerRules.secondsHome", function()
	local zone = WorldLayout.plot(1).delivery
	local edge = zone.center.z - zone.size.z / 2

	-- When who is `studs` from the zone, at 20 studs a second, gets there with a bar of `value` that loses 2.
	local function home(studs: number, value: number): number?
		local from = { x = zone.center.x, z = edge - studs }
		return DangerRules.secondsHome(from, zone, 20, value, 2, HOLE)
	end

	it("is how long it takes, if the beast sleeps until the server sees them there", function()
		expect({ home(20, 10), home(60, 10) }).toEqual({ 1, 3 })
		local least = 2 * (1 + Trip.LagSeconds)
		expect({ home(20, least + 0.1), home(20, least - 0.1) }).toEqual({ 1 })
	end)

	it("is none for who gets nowhere", function()
		local from = { x = zone.center.x, z = edge - 20 }
		expect(DangerRules.secondsHome(from, zone, 0, 50, 2, HOLE)).toBeNil()
	end)

	it("counts the potholes that are left", function()
		local rows = SpawnRules.potholeRows("Meadow")
		local from = { x = zone.center.x, z = rows[1] - 3 }
		local least = HOLE + 2 * ((edge - from.z) / 200 + Trip.LagSeconds)
		expect(DangerRules.secondsHome(from, zone, 200, least + 1, 2, HOLE)).never.toBeNil()
		expect(DangerRules.secondsHome(from, zone, 200, least - 1, 2, HOLE)).toBeNil()
	end)
end)
