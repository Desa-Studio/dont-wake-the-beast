--!strict
-- Tests for Giant: who may not calm it, and that asking many times gives nothing (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local GiantSteps = require(ReplicatedStorage.Tests.server.Services.Giant.GiantSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FIRST = 8000000001

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("GiantCalm refused", function()
	it("from far away, before it wakes up and without a giant", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.put(h, session, GiantSteps.light("Bull", 1))
		expect(GiantSteps.calm(h, session)).toEqual({ ok = false, code = "not_available" })
		assert(h.ctx.Giant.wakeNow("Bull"))
		expect(GiantSteps.calm(h, session)).toEqual({ ok = false, code = "not_available" })
		ServerHarness.run(h, Config.StirSeconds + 0.2)
		GiantSteps.put(h, session, Vector3.new(0, 3, -200))
		expect(GiantSteps.calm(h, session)).toEqual({ ok = false, code = "too_far" })
	end)

	it("with a beast in the arms, whose bar goes on falling", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.wake(h, "Bull")
		CartSteps.capture(h, session)
		GiantSteps.put(h, session, GiantSteps.light("Bull", 1))
		local before = h.ctx.Trip.metersOf(session)[1].rate
		expect(GiantSteps.calm(h, session)).toEqual({ ok = false, code = "carrying" })
		expect(h.ctx.Trip.metersOf(session)[1].rate).toBe(before)
	end)

	it("from a jump that no walk explains", function()
		local player, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.wake(h, "Bull")
		ServerHarness.moveTo(h, player, GiantSteps.light("Bull", 1))
		expect(GiantSteps.calm(h, session)).toEqual({ ok = false, code = "not_available" })
	end)

	it("counts who asks ten times as one", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.put(h, session, GiantSteps.light("Bull", 1))
		for _ = 1, 10 do
			GiantSteps.calm(h, session)
		end
		ServerHarness.run(h, 3)
		local seen = GiantSteps.view(h, session)
		expect(seen.bar.rate).toBe(1)
		expect(seen.bar.value < 4).toBe(true)
	end)
end)
