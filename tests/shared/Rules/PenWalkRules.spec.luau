--!strict
-- Tests for PenWalkRules: where each beast of a pen strolls to and how it gets there (decision D99).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local World = require(ReplicatedStorage.Shared.Config.World)
local PenWalkRules = require(ReplicatedStorage.Shared.Rules.PenWalkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Walk = PenWalkRules.Walk
type Leg = PenWalkRules.Leg

local LEG = PenWalk.LegSeconds
-- Any moment: the clock of a server counts from 1970.
local NOW = 1766400000
local FRAME = 1 / 60
-- What adding up a leg frame by frame may drift, in studs.
local DRIFT = 0.01

local function apart(a: { read x: number, read z: number }, b: { read x: number, read z: number })
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Calls `see` with every beast of every full pen at `count` moments, `every` seconds apart.
local function watch(
	count: number,
	every: number,
	see: (plot: number, slot: number, now: number) -> ()
)
	for moment = 1, count do
		for plot = 1, World.PlotCount do
			for slot = 1, Economy.PenMax do
				see(plot, slot, NOW + moment * every)
			end
		end
	end
end

-- A leg from the origin straight along x, for a beast that faces `facing`.
local function legEast(studs: number, facing: number): Leg
	local to = { x = studs, z = 0 }
	return { from = { x = 0, z = 0 }, to = to, facing = facing, startsAt = 0, walkSeconds = 0 }
end

-- The heading of a beast that goes along +x: -Z is the front of a CFrame turned by 0.
local EAST = -math.pi / 2

describe("PenWalkRules.leg", function()
	it("never leaves the pen", function()
		local closest = math.huge
		-- The leg each beast is on, worked out once for all the instants it lasts.
		local legs: { [number]: PenWalkRules.Leg } = {}
		watch(200, 3.7, function(plot, slot, now)
			local layout, beast = WorldLayout.plot(plot), plot * 100 + slot
			local leg = legs[beast]
			if leg == nil or now >= leg.startsAt + LEG then
				leg = PenWalkRules.leg(plot, slot, now)
				legs[beast] = leg
			end
			local walk = PenWalkRules.at(leg, now)
			closest = math.min(
				closest,
				layout.penSize.x / 2 - math.abs(walk.x - layout.pen.x),
				layout.penSize.z / 2 - math.abs(walk.z - layout.pen.z)
			)
		end)
		expect(closest).toBeGreaterThanOrEqual(PenWalk.Margin - 1e-6)
	end)

	it("starts each leg where the last one ended", function()
		local wrong, moved = 0, 0
		watch(5, LEG, function(plot, slot, now)
			local last, leg =
				PenWalkRules.leg(plot, slot, now - LEG), PenWalkRules.leg(plot, slot, now)
			local follows = apart(last.to, leg.from) == 0 and leg.startsAt == last.startsAt + LEG
			wrong += if follows then 0 else 1
			moved += if apart(leg.from, leg.to) > 1 then 1 else 0
		end)
		expect(wrong).toBe(0)
		expect(moved).toBeGreaterThan(5 * World.PlotCount * Economy.PenMax * 0.9)
	end)

	it("fits the longest walk in a leg", function()
		local longest = 0
		watch(40, LEG, function(plot, slot, now)
			longest = math.max(longest, PenWalkRules.leg(plot, slot, now).walkSeconds)
		end)
		expect(longest).toBeGreaterThan(1)
		-- Even from corner to corner, turning round first.
		local pen = WorldLayout.plot(1).penSize
		local corner = Vector2.new(pen.x - 2 * PenWalk.Margin, pen.z - 2 * PenWalk.Margin).Magnitude
		expect(corner / PenWalk.WalkStuds + PenWalk.TurnSeconds).toBeLessThan(LEG)
		expect(longest).toBeLessThan(corner / PenWalk.WalkStuds + PenWalk.TurnSeconds)
	end)
end)

describe("PenWalkRules.leg of the next slot", function()
	it("takes the beast of the next slot, a leg later, to the very same place", function()
		-- So a beast that moves up a slot after a sale is already where its next leg ends.
		watch(3, LEG, function(plot, slot, now)
			if slot > 1 then
				local middle = PenWalkRules.leg(plot, slot, now).startsAt + LEG / 2
				local leg = PenWalkRules.leg(plot, slot, middle)
				local after = PenWalkRules.leg(plot, slot - 1, middle + LEG)
				expect(apart(leg.to, after.to)).toBe(0)
			end
		end)
	end)
end)

describe("PenWalkRules herd", function()
	it("does not walk the herd in step", function()
		local headings: { [number]: boolean }, walking, kinds = {}, 0, 0
		for slot = 1, Economy.PenMax do
			local walk = PenWalkRules.at(PenWalkRules.leg(1, slot, NOW), NOW)
			local heading = math.round(math.deg(walk.heading))
			kinds += if headings[heading] then 0 else 1
			headings[heading] = true
			walking += if walk.moving then 1 else 0
		end
		expect(kinds).toBeGreaterThan(Economy.PenMax / 2)
		expect(walking).toBeGreaterThan(0)
		expect(walking).toBeLessThan(Economy.PenMax / 2)
	end)

	it("starts no two beasts of a pen at once", function()
		local starts: { [number]: boolean } = {}
		for slot = 1, Economy.PenMax do
			local startsAt = PenWalkRules.leg(1, slot, NOW).startsAt % LEG
			expect(starts[startsAt]).toBeNil()
			starts[startsAt] = true
		end
	end)

	it("rests no two beasts of a full pen on each other", function()
		local closest = math.huge
		for moment = 1, 60 do
			local now = NOW + moment * 1.7
			local resting: { Walk } = {}
			for slot = 1, Economy.PenMax do
				local walk = PenWalkRules.at(PenWalkRules.leg(3, slot, now), now)
				for _, other in if walk.moving then {} else resting do
					closest = math.min(closest, apart(walk, other))
				end
				if not walk.moving then
					table.insert(resting, walk)
				end
			end
		end
		expect(closest).toBeGreaterThanOrEqual(2)
	end)
end)

describe("PenWalkRules.at", function()
	it("gives everyone the same place at the same time", function()
		-- One client has watched the pen for a minute, frame by frame; the other has just come.
		for slot = 1, Economy.PenMax do
			local leg = PenWalkRules.leg(2, slot, NOW)
			local walk = PenWalkRules.at(leg, NOW)
			local now = NOW
			for _ = 1, 60 / FRAME do
				now += FRAME
				if now >= leg.startsAt + LEG then
					leg = PenWalkRules.leg(2, slot, now)
				end
				walk = PenWalkRules.advance(walk, leg, FRAME)
			end
			local late = PenWalkRules.at(PenWalkRules.leg(2, slot, now), now)
			-- A leg begins between two frames: at most a frame of walking apart.
			expect(apart(walk, late)).toBeLessThan(PenWalk.WalkStuds * FRAME + DRIFT)
		end
	end)

	it("walks at 2.5 studs per second and then rests", function()
		local leg = legEast(10, EAST)
		expect(PenWalkRules.at(leg, 0).x).toBeCloseTo(0, 5)
		expect(PenWalkRules.at(leg, 2).x).toBeCloseTo(5, 5)
		expect(PenWalkRules.at(leg, 2).moving).toBe(true)
		local there = PenWalkRules.at(leg, 4.1)
		expect(there.x).toBe(10)
		expect(there.moving).toBe(false)
		expect(there.heading).toBeCloseTo(EAST, 5)
	end)

	it("arrives when its leg says", function()
		watch(3, LEG, function(plot, slot, now)
			local leg = PenWalkRules.leg(plot, slot, now)
			if apart(leg.from, leg.to) < 1 then
				return
			end
			local arrives = leg.startsAt + leg.walkSeconds
			local before = PenWalkRules.at(leg, arrives - 0.05)
			local after = PenWalkRules.at(leg, arrives + 0.05)
			expect({ before = before.moving, after = after.moving }).toEqual({
				before = true,
				after = false,
			})
		end)
	end)
end)

describe("PenWalkRules.advance", function()
	it("never moves more than its step", function()
		local random = Random.new(1)
		local pen = WorldLayout.plot(4).pen
		local most = 0
		for try = 1, 500 do
			local from: Walk = {
				x = pen.x + random:NextNumber(-10, 10),
				z = pen.z + random:NextNumber(-6, 6),
				heading = random:NextNumber(-math.pi, math.pi),
				moving = false,
			}
			local leg = PenWalkRules.leg(4, try % Economy.PenMax + 1, NOW + try)
			local seconds = random:NextNumber(0, 1)
			local walk = PenWalkRules.advance(from, leg, seconds)
			most = math.max(most, apart(from, walk) - PenWalk.WalkStuds * seconds)
		end
		expect(most).toBeLessThanOrEqual(1e-9)
	end)
end)

describe("PenWalkRules turning", function()
	it("turns instead of snapping when a leg begins", function()
		-- It faces the other way: half way through the turn it is at right angles.
		local leg = legEast(10, -EAST)
		local from = PenWalkRules.at(leg, 0)
		local half = PenWalkRules.advance(from, leg, PenWalk.TurnSeconds / 2)
		local done = PenWalkRules.advance(from, leg, PenWalk.TurnSeconds)
		expect(math.abs(math.sin(half.heading))).toBeCloseTo(0, 5)
		expect(math.cos(done.heading - EAST)).toBeCloseTo(1, 5)
		-- And it does not walk backwards or sideways meanwhile.
		expect(half.x).toBeCloseTo(0, 5)
		expect(done.x).toBeGreaterThan(0)
	end)

	it("takes the short way round", function()
		local leg = legEast(10, EAST + math.rad(20) + 2 * math.pi)
		local turned = PenWalkRules.advance(PenWalkRules.at(leg, 0), leg, PenWalk.TurnSeconds)
		expect(math.abs(turned.heading - leg.facing)).toBeCloseTo(math.rad(20), 5)
	end)

	it("goes on from wherever it is to the end of any leg", function()
		local far: Walk = { x = -3, z = 4, heading = 1, moving = false }
		local leg = legEast(6, EAST)
		local walk = PenWalkRules.advance(far, leg, 0.1)
		expect(apart(far, walk)).toBeLessThan(0.3)
		for _ = 1, 10 / FRAME do
			walk = PenWalkRules.advance(walk, leg, FRAME)
		end
		expect(walk.x).toBe(6)
		expect(walk.z).toBe(0)
		expect(walk.moving).toBe(false)
	end)
end)

describe("PenWalkRules.clearSpot", function()
	-- The spots `count` beasts that stand still get, one after another.
	local function crowd(count: number): { WorldLayout.Point }
		local taken: { WorldLayout.Point } = {}
		for _ = 1, count do
			table.insert(taken, PenWalkRules.clearSpot(1, taken))
		end
		return taken
	end

	it("gives two rows of large beasts room, while the pen has it", function()
		local spots = crowd(12)
		for at, spot in spots do
			for other = 1, at - 1 do
				-- Beside each other, or one behind the other: a large Snorehorn is 3.3 by 7.9 studs.
				local x, z = math.abs(spot.x - spots[other].x), math.abs(spot.z - spots[other].z)
				expect(x > 4 or z > 8).toBe(true)
			end
		end
	end)

	it("gives each beast of a full pen its own spot", function()
		local spots = crowd(Economy.PenMax)
		local seen: { [string]: boolean } = {}
		for _, spot in spots do
			expect(seen[`{spot.x} {spot.z}`]).toBeNil()
			seen[`{spot.x} {spot.z}`] = true
		end
	end)
end)
