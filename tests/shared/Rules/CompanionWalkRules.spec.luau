--!strict
-- Tests for CompanionWalkRules: a companion goes behind its player without trembling, without going through
-- them and without being left behind, and sits, sleeps and jumps (spec 007, M1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local CompanionWalkRules = require(ReplicatedStorage.Shared.Rules.CompanionWalkRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Owner = CompanionWalkRules.Owner
type Walk = CompanionWalkRules.Walk

local FRAME = 1 / 60
-- Facing -Z, as CFrame.Angles(0, 0, 0) does.
local START: Owner = { x = 0, z = 0, heading = 0 }

local function apart(walk: Walk, owner: Owner): number
	return math.sqrt((walk.x - owner.x) ^ 2 + (walk.z - owner.z) ^ 2)
end

-- How far `walk` is from `owner` along `heading`, where behind is negative, and to one side of it.
local function from(walk: Walk, owner: Owner, heading: number): (number, number)
	local dx, dz = walk.x - owner.x, walk.z - owner.z
	local sin, cos = math.sin(heading), math.cos(heading)
	return -dx * sin - dz * cos, dx * cos - dz * sin
end

-- The owner walks from `owner` at `speed` studs per second along `heading` for `seconds`, `frame` seconds
-- each step. `see` gets the walk before and after each one.
local function go(
	walk: Walk,
	owner: Owner,
	speed: number,
	heading: number,
	seconds: number,
	see: ((was: Walk, now: Walk, owner: Owner) -> ())?,
	frame: number?
): (Walk, Owner)
	local step = frame or FRAME
	for _ = 1, math.round(seconds / step) do
		owner = {
			x = owner.x - math.sin(heading) * speed * step,
			z = owner.z - math.cos(heading) * speed * step,
			heading = heading,
		}
		local now = CompanionWalkRules.step(walk, owner, step)
		if see then
			see(walk, now, owner)
		end
		walk = now
	end
	return walk, owner
end

local function studsOf(was: Walk, now: Walk): number
	return math.sqrt((now.x - was.x) ^ 2 + (now.z - was.z) ^ 2)
end

describe("A companion that walks", function()
	it("starts four studs from its player, to one side of their back", function()
		local walk = CompanionWalkRules.behind(START)

		expect(apart(walk, START)).toBeCloseTo(Config.FollowStuds)
		expect(walk.z).toBeCloseTo(Config.FollowStuds * math.cos(math.rad(Config.SideDegrees)))
		expect(walk.moving).toBe(false)
	end)

	it("runs at the side of its player at any speed, a little behind, where it shows", function()
		for _, speed in { 8, 16, 32, 60 } do
			local walk, owner = go(CompanionWalkRules.behind(START), START, speed, 1, 4)

			local along, aside = from(walk, owner, 1)
			expect({ speed, along < -1.5, along > -2.5 }).toEqual({ speed, true, true })
			expect({ speed, math.abs(aside) > 3 }).toEqual({ speed, true })
			expect(math.cos(walk.heading - 1)).toBeGreaterThan(0.98)
			expect(walk.speed).toBeGreaterThan(speed * 0.95)
			expect(walk.speed).toBeLessThan(speed * 1.05)
		end
	end)

	it("keeps to the side it is on when its player turns back", function()
		local walk, owner = go(CompanionWalkRules.behind(START), START, 16, 0, 2)
		local _, before = from(walk, owner, 0)
		walk, owner = go(walk, owner, 16, math.pi, 2, function(_, now, at)
			local _, aside = from(now, at, 0)
			expect(aside * before).toBeGreaterThan(0)
		end)

		local along = from(walk, owner, math.pi)
		expect(along).toBeLessThan(-1.5)
	end)

	it("does not tremble: at an even pace every frame takes it as far as the last one", function()
		local walk, owner = go(CompanionWalkRules.behind(START), START, 16, 0, 4)
		local last: number? = nil
		go(walk, owner, 16, 0, 1, function(was, now)
			local studs = studsOf(was, now)
			if last then
				expect(math.abs(studs - last)).toBeLessThan(0.005)
			end
			last = studs
		end)
	end)
end)

describe("A companion whose player stands", function()
	it("stays put while its player stands, turns or trembles", function()
		local walk = CompanionWalkRules.behind(START)
		for frame = 1, 240 do
			local owner =
				{ x = 0.05 * math.sin(frame * 9), z = 0.05 * math.cos(frame * 7), heading = frame }
			local now = CompanionWalkRules.step(walk, owner, FRAME)
			expect(studsOf(walk, now)).toBe(0)
			walk = now
		end
	end)

	it("stops at its place once its player stops", function()
		local walk, owner = go(CompanionWalkRules.behind(START), START, 16, 0, 3)
		walk, owner = go(walk, owner, 0, 0, 2)

		expect(walk.moving).toBe(false)
		expect(walk.speed).toBeLessThan(0.1)
		expect(math.abs(apart(walk, owner) - Config.FollowStuds)).toBeLessThan(0.3)
	end)
end)

describe("A companion in the way", function()
	it("never lets a player go through it, and gets round to their back", function()
		local walk, owner = CompanionWalkRules.behind(START), START
		-- Straight at it.
		local heading = math.atan2(-walk.x, -walk.z)
		local nearest = math.huge
		walk, owner = go(walk, owner, 16, heading, 3, function(_, now, at)
			nearest = math.min(nearest, apart(now, at))
		end)

		expect(nearest).toBeGreaterThan(Config.NearStuds - 1e-6)
		local along = from(walk, owner, heading)
		expect(along).toBeLessThan(-1.5)
	end)

	it("is beside a player who was moved far away at once", function()
		local walk = go(CompanionWalkRules.behind(START), START, 16, 0, 1)
		local there: Owner = { x = 400, z = -900, heading = 2 }

		local now = CompanionWalkRules.step(walk, there, FRAME)

		expect(apart(now, there)).toBeCloseTo(Config.FollowStuds)
		expect(now.speed).toBe(0)
	end)

	it("goes the same way at 20 frames per second as at 120", function()
		local slow = go(CompanionWalkRules.behind(START), START, 16, 0.5, 3, nil, 1 / 20)
		local fast = go(CompanionWalkRules.behind(START), START, 16, 0.5, 3, nil, 1 / 120)

		expect(math.abs(slow.x - fast.x)).toBeLessThan(0.6)
		expect(math.abs(slow.z - fast.z)).toBeLessThan(0.6)
	end)
end)

describe("The stride of a companion", function()
	it("keeps up with the ground, faster the smaller it is", function()
		local gait = CompanionWalkRules.gait

		expect((gait("Run", 14, 3))).toBeCloseTo(14 / (3 * Config.RunStride))
		expect((gait("Run", 14, 2.8))).toBeGreaterThan((gait("Run", 14, 3)))
		expect((gait("Walk", 3, 3))).toBeCloseTo(3 / (3 * Config.WalkStride))
		expect((gait("Walk", 0.1, 3))).toBe(Config.PaceLeast)
	end)

	it("leaps once its legs can go no faster, and no farther than looks right", function()
		local fits = Config.PaceMost * Config.RunStride * 2
		local pace, leap = CompanionWalkRules.gait("Run", fits * 1.5, 2)
		expect(pace).toBe(Config.PaceMost)
		expect(leap).toBeCloseTo(1.5)

		local _, short = CompanionWalkRules.gait("Run", fits * 0.9, 2)
		expect(short).toBe(1)
		local _, long = CompanionWalkRules.gait("Run", fits * 9, 2)
		expect(long).toBe(Config.LeapMost)
	end)

	it("is that of the clip when it goes nowhere", function()
		for _, doing in { "Idle", "Sit", "Sleep" } :: { CompanionWalkRules.Doing } do
			local pace, leap = CompanionWalkRules.gait(doing, 9, 2)
			expect(pace).toBe(1)
			expect(leap).toBe(1)
		end
	end)
end)

describe("What a companion does", function()
	it("walks after a slow player and runs after a fast one", function()
		local slow = go(CompanionWalkRules.behind(START), START, 6, 0, 3)
		local fast = go(CompanionWalkRules.behind(START), START, 16, 0, 3)

		expect(CompanionWalkRules.doing(slow, false)).toBe("Walk")
		expect(CompanionWalkRules.doing(fast, false)).toBe("Run")
	end)

	it("sits down a while after its player stops, and gets up when they go", function()
		local walk, owner = go(CompanionWalkRules.behind(START), START, 0, 0, Config.SitSeconds / 2)
		expect(CompanionWalkRules.doing(walk, false)).toBe("Idle")
		walk, owner = go(walk, owner, 0, 0, Config.SitSeconds)
		expect(CompanionWalkRules.doing(walk, false)).toBe("Sit")
		walk = go(walk, owner, 16, 0, 1)

		expect(CompanionWalkRules.doing(walk, false)).toBe("Run")
	end)

	it("goes to its bed, sleeps there and comes back", function()
		local walk, bed = CompanionWalkRules.behind(START), { x = 6, z = 0 }
		walk = CompanionWalkRules.step(walk, START, FRAME, bed)
		expect(CompanionWalkRules.doing(walk, true)).toBe("Walk")
		for _ = 1, 180 do
			walk = CompanionWalkRules.step(walk, START, FRAME, bed)
		end
		expect(math.abs(walk.x - bed.x) + math.abs(walk.z - bed.z)).toBeLessThan(0.3)
		expect(CompanionWalkRules.doing(walk, true)).toBe("Sleep")
		walk = go(walk, START, 0, 0, 2)

		expect(apart(walk, START)).toBeLessThan(Config.StartStuds)
		expect(CompanionWalkRules.doing(walk, false)).never.toBe("Sleep")
	end)

	it("jumps as many times as it is glad, from the ground to the ground", function()
		local seconds = Config.JoySeconds
		expect(CompanionWalkRules.joy(0, 2)).toBeCloseTo(0)
		expect(CompanionWalkRules.joy(seconds / 2, 2)).toBeCloseTo(Config.JoyStuds)
		expect(CompanionWalkRules.joy(seconds, 2)).toBeCloseTo(0)
		expect(CompanionWalkRules.joy(seconds * 1.5, 2)).toBeCloseTo(Config.JoyStuds)
		expect(CompanionWalkRules.joy(seconds * 2.5, 2)).toBe(0)
	end)
end)
