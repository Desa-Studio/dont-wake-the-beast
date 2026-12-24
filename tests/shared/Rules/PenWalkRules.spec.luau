--!strict
-- Tests for PenWalkRules: how the beasts of a pen stroll and sleep in their places (decision D99), and
-- that none is ever inside another (spec 005, C08).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local PenLayoutRules = require(ReplicatedStorage.Shared.Rules.PenLayoutRules)
local PenWalkRules = require(ReplicatedStorage.Shared.Rules.PenWalkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local PenSteps = require(ReplicatedStorage.Tests.shared.Rules.PenSteps)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Walk = PenWalkRules.Walk

-- Any moment: the clock of a server counts from 1970.
local NOW = 1766400000
local CYCLE = PenWalk.StrollSeconds + PenWalk.RestSeconds
local FRAME = 1 / 60

local function apart(a: Walk, b: Walk): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

describe("PenWalkRules.at", function()
	it("has no beast inside another, whatever the pen holds and wherever they are", function()
		local worst = -math.huge
		for count = 2, Economy.PenMax do
			local bodies = PenSteps.herd(Random.new(count), count)
			local layout = PenLayoutRules.layout(count % 8 + 1, bodies)
			for moment = 0, 40 do
				worst = math.max(worst, PenSteps.deepest(layout, bodies, NOW + moment * 2.3))
			end
		end
		expect(worst).toBeLessThan(0)
	end)

	it("keeps them in the pen, but for what a long one swings out at a corner", function()
		local worst = -math.huge
		for count = 1, Economy.PenMax do
			local bodies = PenSteps.herd(Random.new(count), count)
			local layout, plot = PenLayoutRules.layout(3, bodies), WorldLayout.plot(3)
			for moment = 0, 40 do
				local now = NOW + moment * 2.3
				local out = PenSteps.farthestOut(layout, bodies, now, plot.pen, plot.penSize)
				worst = math.max(worst, out)
			end
		end
		expect(worst).toBeLessThanOrEqual(PenWalk.Over)
	end)
end)

local bodies = PenSteps.herd(Random.new(7), Economy.PenMax)
local layout = PenLayoutRules.layout(1, bodies)

describe("PenWalkRules.at in time", function()
	it("never jumps, and walks at the pace of a stroll", function()
		local most, fastest = 0, 0
		for _, body in bodies do
			local last = PenWalkRules.at(layout, body.slot, NOW)
			for frame = 1, 2 * CYCLE / FRAME do
				local walk = PenWalkRules.at(layout, body.slot, NOW + frame * FRAME)
				local studs = apart(last, walk)
				most = math.max(most, if last.moving or walk.moving then 0 else studs)
				fastest = math.max(fastest, studs / FRAME)
				last = walk
			end
		end
		-- One that does not walk does not move.
		expect(most).toBe(0)
		-- Round the outside of a corner it goes faster than along a side.
		expect(fastest).toBeLessThan(PenWalk.WalkStuds * 6)
	end)

	it("takes turns: they stroll for a while and rest for another", function()
		local strolling, resting = 0, 0
		for second = 0, CYCLE - 1 do
			local moving = 0
			for _, body in bodies do
				local walk = PenWalkRules.at(layout, body.slot, NOW + second + 0.5)
				moving += if walk.moving then 1 else 0
				expect(walk.moving and walk.asleep).toBe(false)
			end
			strolling += if moving > 0 then 1 else 0
			resting += if moving == 0 then 1 else 0
		end
		expect(strolling).toBe(PenWalk.StrollSeconds)
		expect(resting).toBe(PenWalk.RestSeconds)
	end)
end)

describe("PenWalkRules.at in the rows", function()
	it("has some of those in the rows asleep and some awake", function()
		local asleep, awake = 0, 0
		for _, body in bodies do
			if layout.seats[body.slot].studs == nil then
				local walk = PenWalkRules.at(layout, body.slot, NOW)
				asleep += if walk.asleep then 1 else 0
				awake += if walk.asleep then 0 else 1
			end
		end
		expect(asleep).toBeGreaterThan(0)
		expect(awake).toBeGreaterThan(0)
	end)
end)

describe("PenWalkRules.between", function()
	local from: Walk = { x = 0, z = 0, heading = 0, moving = false, asleep = true }
	local to: Walk = { x = 10, z = 0, heading = math.pi, moving = false, asleep = true }

	it("walks to the new place facing it, and ends as it has to be", function()
		local half = PenWalkRules.between(from, to, 0.5)
		expect(half.x).toBeCloseTo(5, 5)
		expect(half.moving and not half.asleep).toBe(true)
		-- The front is -z turned by the heading: towards +x.
		expect(-math.sin(half.heading)).toBeCloseTo(1, 5)
		expect(PenWalkRules.between(from, to, 1)).toEqual(to)
		expect(math.cos(PenWalkRules.between(from, to, 0.9999).heading)).toBeCloseTo(-1, 2)
	end)

	it("only steps aside to a place close by", function()
		local close: Walk = { x = 1, z = 0, heading = 0.1, moving = false, asleep = false }
		for share = 0, 1, 0.1 do
			expect(math.abs(PenWalkRules.between(from, close, share).heading)).toBeLessThan(0.11)
		end
	end)
end)
