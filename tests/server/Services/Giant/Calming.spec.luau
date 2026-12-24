--!strict
-- Tests for Giant: what counts as calming it, for how long and with what goal (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local GiantSteps = require(ReplicatedStorage.Tests.server.Services.Giant.GiantSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FIRST, SECOND, THIRD = 8000000001, 8000000002, 8000000003

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Giant while they calm it", function()
	it("counts each second of who stands still on a light, and stops when they walk off", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, session, "Bull", 1)
		ServerHarness.run(h, 4)

		local seen = GiantSteps.view(h, session)
		expect(seen.calming).toBe(true)
		expect(seen.bar.rate).toBe(1)
		-- What the clients of the others draw it with.
		expect(session.player:GetAttribute("CalmsGiant")).toBe(true)
		-- The client is told at once that they calm it, and counts on from there.
		local helped = seen.helped + h.clock:now() - seen.bar.at
		expect(math.abs(helped - 4) < 0.7).toBe(true)

		GiantSteps.put(h, session, GiantSteps.light("Bull", 1) + Vector3.new(0, 0, 3))
		ServerHarness.run(h, 1)
		local after = GiantSteps.view(h, session)
		expect(after.calming).toBe(false)
		expect(after.bar.rate).toBe(0)
		expect(session.player:GetAttribute("CalmsGiant")).toBeNil()
		ServerHarness.run(h, 3)
		expect(GiantSteps.view(h, session).bar.value).toBeCloseTo(after.bar.value)
	end)

	it("begins once who asks for it on the move stops, and forgets it if they go on", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, session, "Bull", 3)
		-- Slides 3 studs in the first frames.
		for step = 1, 3 do
			GiantSteps.put(h, session, GiantSteps.light("Bull", 3) + Vector3.new(0, 0, step))
			ServerHarness.step(h, 0.05)
		end
		expect(GiantSteps.view(h, session).bar.value).toBe(0)
		ServerHarness.run(h, 1)
		expect(GiantSteps.view(h, session).calming).toBe(true)

		GiantSteps.calm(h, session, false)
		expect(GiantSteps.view(h, session).calming).toBe(false)
		GiantSteps.calm(h, session)
		for step = 1, 30 do
			GiantSteps.put(h, session, GiantSteps.light("Bull", 3) + Vector3.new(0, 0, step % 5))
			ServerHarness.step(h, 0.05)
		end
		ServerHarness.run(h, 1)
		expect(GiantSteps.view(h, session).calming).toBe(false)
	end)
end)

describe("Giant and the players there are", function()
	it("does not spend a charge of Calm", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		local charges = h.ctx.Trip.calmChargesOf(session)
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, session, "Bull", 1)
		ServerHarness.run(h, 6)
		expect(h.ctx.Trip.calmChargesOf(session)).toBe(charges)
	end)

	it("keeps the goal when somebody comes in and lowers it when somebody leaves", function()
		local _, first = PenSteps.seeded(h, FIRST, {})
		local second = PenSteps.seeded(h, SECOND, {})
		GiantSteps.wake(h, "Bull")
		expect(GiantSteps.view(h, first).goal).toBe(GiantRules.goalFor(2))
		local third = PenSteps.seeded(h, THIRD, {})
		expect(GiantSteps.view(h, first).goal).toBe(GiantRules.goalFor(2))
		h.players:leave(second)
		h.players:leave(third)
		ServerHarness.run(h, 1)
		expect(GiantSteps.view(h, first).goal).toBe(GiantRules.goalFor(1))
	end)

	it("tells both when one takes the place of another at once", function()
		local _, first = PenSteps.seeded(h, FIRST, {})
		local _, second = PenSteps.seeded(h, SECOND, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, first, "Bull", 1)
		ServerHarness.run(h, 1)
		expect(GiantSteps.view(h, first).calming).toBe(true)

		GiantSteps.calm(h, first, false)
		GiantSteps.help(h, second, "Bull", 2)
		ServerHarness.run(h, 1)
		expect(GiantSteps.view(h, first).calming).toBe(false)
		expect(GiantSteps.view(h, second).calming).toBe(true)
	end)

	it("keeps the calm of who left", function()
		local _, first = PenSteps.seeded(h, FIRST, {})
		local player, second = PenSteps.seeded(h, SECOND, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, second, "Bull", 2)
		ServerHarness.run(h, 5)
		h.players:leave(player)
		local seen = GiantSteps.view(h, first)
		expect(seen.bar.value > 4).toBe(true)
		expect(seen.bar.rate).toBe(0)
	end)
end)
