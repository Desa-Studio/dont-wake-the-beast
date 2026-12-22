--!strict
-- Tests for LooseRules: how long a loose beast lasts and how an awake one runs inside the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A box so big that nothing in these tests reaches its edge, and one of 200 studs around 0.
local BIG: WorldLayout.Zone = { center = { x = 0, z = 0 }, size = { x = 10000, z = 10000 } }
local BOX: WorldLayout.Zone = { center = { x = 0, z = 0 }, size = { x = 200, z = 200 } }

describe("LooseRules", function()
	it("expires 10 s after the escape", function()
		expect(LooseRules.expiresAt(1000)).toBe(1010)
	end)

	it("runs 10 studs per second along its heading", function()
		local at, heading = LooseRules.run({ x = 0, z = 0 }, { x = 1, z = 0 }, 1, BIG)

		expect(at).toEqual({ x = 10, z = 0 })
		expect(heading).toEqual({ x = 1, z = 0 })
	end)

	it("turns back at the edge and never leaves the bounds", function()
		local at, heading = LooseRules.run({ x = 95, z = 0 }, { x = 1, z = 0 }, 1, BOX)

		expect(at).toEqual({ x = 95, z = 0 })
		expect(heading).toEqual({ x = -1, z = 0 })
		local far = LooseRules.run({ x = -90, z = 50 }, { x = -0.6, z = 0.8 }, 100, BOX)
		expect(WorldLayout.inRectangle(far, BOX.center, BOX.size)).toBe(true)
	end)

	it("gives the same unit heading for the same seed", function()
		local first = LooseRules.heading(Random.new(7))
		local second = LooseRules.heading(Random.new(7))

		expect(first).toEqual(second)
		expect(math.abs(first.x ^ 2 + first.z ^ 2 - 1) < 1e-9).toBe(true)
	end)
end)

describe("LooseRules around who lost the beast", function()
	it("heads within its spread of the way it runs off", function()
		local rng = Random.new(7)
		local narrowest = math.cos(math.rad(Trip.LooseSpreadDegrees))
		local left, right = false, false
		for _ = 1, 200 do
			local heading = LooseRules.heading(rng, { x = 0, z = -1 })
			expect(-heading.z >= narrowest - 1e-9).toBe(true)
			left, right = left or heading.x < 0, right or heading.x > 0
		end
		expect(left and right).toBe(true)
	end)

	it("lands diagonally ahead of who lost it, on the side asked, and runs off that way", function()
		local reach = Trip.LooseDropStuds * math.sqrt(0.5)
		for _, side in { 1, -1 } do
			local at, away = LooseRules.escape({ x = 0, z = 0 }, { x = 0, z = -1 }, side, BIG)
			expect({ math.abs(at.x - side * reach) < 1e-9, math.abs(at.z + reach) < 1e-9 }).toEqual({
				true,
				true,
			})
			expect(math.abs(away.x * reach - away.z * -side * reach) < 1e-9).toBe(true)
		end
	end)

	it("lands inside the bounds", function()
		local edge = LooseRules.escape({ x = 99, z = 0 }, { x = 1, z = 0 }, 1, BOX)
		expect(edge.x).toBe(100)
	end)

	it("never crosses the way of who lost it while they walk on", function()
		local rng = Random.new(3)
		for index = 1, 100 do
			local side = if index % 2 == 0 then 1 else -1
			local at, away = LooseRules.escape({ x = 0, z = 0 }, { x = 0, z = -1 }, side, BIG)
			local ran = LooseRules.run(at, LooseRules.heading(rng, away), 9, BIG)
			expect(ran.x * side >= at.x * side - 1e-6).toBe(true)
		end
	end)

	it("gives every creature the time to get up before it runs", function()
		for name, creature in Creatures do
			local awake = creature.Clips.Awake
			expect({ name, awake ~= nil and awake.Seconds <= Trip.LooseRiseSeconds }).toEqual({
				name,
				true,
			})
		end
	end)
end)
