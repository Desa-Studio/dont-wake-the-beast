--!strict
-- Tests for GuardRules: who wakes the mother of a beast up, how fast she runs behind who took it, which
-- way, and what a player who walks and one who sprints get (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local GuardRules = require(ReplicatedStorage.Shared.Rules.GuardRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local TICK = Config.CheckSeconds
-- The Speed of somebody who has just done the tutorial, and a beast of Meadow they can take.
local NOVICE = 150
local RARE = BeastRegistry.get("meadow_rare")

local function walkingPace(speed: number, sprinting: boolean): number
	return Movement.BaseWalkSpeed
		* MovementRules.walkFactor({
			speed = speed,
			weight = RARE.weight,
			sprinting = sprinting,
			restless = false,
		})
end

-- Takes a Rare `along` of the strip of Meadow straight to the plaza, sprinting for the first `sprint`
-- seconds after she gets up, and returns how many times she caught who carries it.
local function wayHome(speed: number, along: number, sprint: number): number
	local strip = WorldLayout.biome("Meadow")
	local z = -(strip.start + strip.length * along)
	local guard = GuardRules.wake({ x = 0, z = z }, "Meadow", 0)
	local now, bites = 0, 0
	while guard.state ~= "Leave" and now < 60 do
		now += TICK
		local runs = now > Config.RiseSeconds and now <= Config.RiseSeconds + sprint
		z += walkingPace(speed, runs) * TICK
		local pace = GuardRules.speedFor(speed, RARE.weight)
		if GuardRules.step(guard, { x = 0, z = z }, pace, now, TICK) == "bite" then
			bites += 1
		end
	end
	return bites
end

describe("GuardRules.wakes", function()
	it("wakes for a Rare or better, and lets the others go", function()
		expect(GuardRules.wakes("Common")).toBe(false)
		expect(GuardRules.wakes("Uncommon")).toBe(false)
		expect(GuardRules.wakes("Rare")).toBe(true)
		expect(GuardRules.wakes("Epic")).toBe(true)
		expect(GuardRules.wakes("Legendary")).toBe(true)
	end)
end)

describe("GuardRules.hasRoom", function()
	it("wants a way home that a bite leaves easy", function()
		local function room(speed: number, distance: number): boolean
			return GuardRules.hasRoom({
				speed = speed,
				weight = RARE.weight,
				drain = RARE.sleepDrain,
				distance = distance,
			})
		end
		expect(room(NOVICE, 330)).toBe(false)
		expect(room(NOVICE, 100)).toBe(true)
		expect(room(1000, 330)).toBe(true)
	end)
end)

describe("GuardRules.speedFor", function()
	it("is faster than who walks with the load and slower than who sprints", function()
		for _, speed in { 0, NOVICE, 2000, 8000 } do
			local pace = GuardRules.speedFor(speed, RARE.weight)
			expect(pace > walkingPace(speed, false)).toBe(true)
			expect(pace < walkingPace(speed, true)).toBe(true)
		end
		-- Near the top speed there is no room left for a Sprint: who walks leaves her behind too.
		for _, speed in { 20000, 1e7 } do
			local pace = GuardRules.speedFor(speed, RARE.weight)
			expect(pace < walkingPace(speed, false)).toBe(true)
		end
		expect(GuardRules.speedFor(NOVICE, RARE.weight)).toBeCloseTo(
			walkingPace(NOVICE, false) * Config.PaceShare
		)
	end)
end)

describe("GuardRules.wake", function()
	it("gets up behind the player, on the side away from the plaza", function()
		local guard = GuardRules.wake({ x = 10, z = -300 }, "Meadow", 5)

		expect(guard.at).toEqual({ x = 10, z = -300 - Config.StartStuds })
		expect(guard.state).toBe("Rise")
	end)

	it("stays inside the strip at its far end, beside the player instead", function()
		local strip = WorldLayout.biome("Meadow")
		local far = -(strip.start + strip.length)
		local guard = GuardRules.wake({ x = 10, z = far + 8 }, "Meadow", 0)

		expect(guard.at.z >= far).toBe(true)
		expect(guard.at.x < 10).toBe(true)
		expect(math.abs(guard.at.x) <= strip.width / 2).toBe(true)
	end)
end)

describe("GuardRules.step", function()
	it("does not move until she is up", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0)
		GuardRules.step(guard, { x = 0, z = -290 }, 20, Config.RiseSeconds - 0.1, TICK)
		expect(guard.at.z).toBe(-300 - Config.StartStuds)

		GuardRules.step(guard, { x = 0, z = -290 }, 20, Config.RiseSeconds, TICK)
		GuardRules.step(guard, { x = 0, z = -290 }, 20, Config.RiseSeconds + TICK, TICK)
		expect(guard.state).toBe("Run")
		expect(guard.at.z).toBeCloseTo(-300 - Config.StartStuds + 20 * TICK)
	end)

	it("goes the way the player went, round what they went round", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0)
		local now, widest = 0, 0
		-- To the side, along and back: straight at them she would cut the corner.
		local x, z = 0, -300
		while guard.state ~= "Sit" and now < 30 do
			now += TICK
			if x < 40 then
				x += 2
			elseif z < -240 then
				z += 2
			end
			GuardRules.step(guard, { x = x, z = z }, 16, now, TICK)
			if guard.at.z < -298 then
				widest = math.max(widest, guard.at.x)
			end
		end
		expect(guard.state).toBe("Sit")
		expect(widest > 35).toBe(true)
	end)
end)

describe("GuardRules when she has enough", function()
	it("sits down after a bite, goes on, and has enough after the last one", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0)
		local still, now, bites = { x = 0, z = -300 }, 0, {}
		while guard.state ~= "Leave" and now < 60 do
			now += TICK
			if GuardRules.step(guard, still, 16, now, TICK) == "bite" then
				table.insert(bites, now)
			end
		end
		expect(#bites).toBe(Config.MostBites)
		expect(bites[2] - bites[1] >= Config.SitSeconds).toBe(true)
	end)

	it("lets go of who leaves her biome and of who holds out", function()
		local guard = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0)
		GuardRules.step(guard, { x = 0, z = -61 }, 16, 1, TICK)
		expect(guard.state).toBe("Rise")
		GuardRules.step(guard, { x = 0, z = -59 }, 16, 1.1, TICK)
		expect(guard.state).toBe("Leave")

		local tired = GuardRules.wake({ x = 0, z = -300 }, "Meadow", 0)
		GuardRules.step(tired, { x = 0, z = -100 }, 1, Config.TiredSeconds, TICK)
		expect(tired.state).toBe("Leave")
	end)
end)

describe("GuardRules on the way home", function()
	it("catches once who only walks, wherever the Rare slept", function()
		for _, along in { 0.6, 0.7, 0.8 } do
			expect(wayHome(NOVICE, along, 0)).toBe(1)
		end
	end)

	it("never catches who sprints a third of the way", function()
		for _, along in { 0.6, 0.7, 0.8 } do
			expect(wayHome(NOVICE, along, 6)).toBe(0)
		end
	end)

	it("does not catch who trained, even without a sprint", function()
		expect(wayHome(3000, 0.6, 0)).toBe(0)
	end)
end)
