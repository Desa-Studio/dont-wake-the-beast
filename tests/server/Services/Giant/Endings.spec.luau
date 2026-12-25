--!strict
-- Tests for Giant: its two endings: what each one gives and what it leaves alone (spec 007, G1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Giant)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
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

type Session = Context.Session

local FIRST, SECOND, THIRD = 8000000001, 8000000002, 8000000003

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Giant when it is calmed", function()
	it("sleeps again as soon as the bar is full, and pays once who helped for 5 s", function()
		local _, first = PenSteps.seeded(h, FIRST, { beasts = PenSteps.beasts(3, "meadow_rare") })
		local _, second = PenSteps.seeded(h, SECOND, {})
		GiantSteps.wake(h, "Bull")
		local rate = h.ctx.Pen.rateOf(first)
		GiantSteps.help(h, second, "Bull", 2)
		ServerHarness.run(h, 2)
		GiantSteps.calm(h, second, false)
		GiantSteps.help(h, first, "Bull", 1)
		ServerHarness.run(h, GiantRules.goalFor(2))

		local seen = GiantSteps.view(h, first)
		expect(seen.ending).toBe("Calmed")
		expect(seen.paid).toBe(GiantRules.reward(rate))
		expect(h.ctx.Wallet.balanceOf(first)).toBe(GiantRules.reward(rate))
		expect(GiantSteps.view(h, second).paid).toBeNil()
		expect(h.ctx.Wallet.balanceOf(second)).toBe(0)
		ServerHarness.run(h, Config.EndSeconds)
		-- One badge, for who helped: they earn others with their beasts.
		local calmed = 0
		for _, name in h.badges.asked do
			calmed += if name == "GiantCalmed" then 1 else 0
		end
		expect(calmed).toBe(1)
		expect(GiantSteps.told(h, first)).toBeNil()
		expect(h.ctx.Wallet.balanceOf(first)).toBe(GiantRules.reward(rate))
	end)

	it("does not pay who left and came back for what they helped before", function()
		local player, first = PenSteps.seeded(h, FIRST, {})
		local _, second = PenSteps.seeded(h, SECOND, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, first, "Bull", 1)
		ServerHarness.run(h, 8)
		h.players:leave(player)
		local _, again = PenSteps.seeded(h, FIRST, {})
		GiantSteps.help(h, second, "Bull", 2)
		ServerHarness.run(h, 30)
		expect(GiantSteps.view(h, second).ending).toBe("Calmed")
		expect(h.ctx.Wallet.balanceOf(again)).toBe(0)
	end)
end)

describe("Giant with one player", function()
	it("is within reach of one player alone who takes 30 s to get there", function()
		local _, session = PenSteps.seeded(h, FIRST, {})
		GiantSteps.wake(h, "Bull")
		ServerHarness.run(h, 30)
		GiantSteps.help(h, session, "Bull", 1)
		ServerHarness.run(h, 29)
		expect(GiantSteps.view(h, session).ending).toBe("Calmed")
	end)
end)

describe("Giant once it sleeps again", function()
	it("keeps every bar from falling for 60 s, also for who comes in then", function()
		local _, first = PenSteps.seeded(h, FIRST, {})
		local _, carrier = PenSteps.seeded(h, SECOND, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, first, "Bull", 1)
		ServerHarness.run(h, GiantRules.goalFor(2) + 1)
		expect(GiantSteps.view(h, first).ending).toBe("Calmed")

		CartSteps.capture(h, carrier)
		local function bar(session: Session): number
			return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
		end
		local full = bar(carrier)
		ServerHarness.run(h, 20)
		expect(bar(carrier)).toBe(full)
		local _, late = PenSteps.seeded(h, THIRD, {})
		CartSteps.capture(h, late)
		ServerHarness.run(h, 5)
		expect(bar(late)).toBe(full)

		ServerHarness.run(h, Config.DeepSleepSeconds - 20)
		local before = bar(late)
		ServerHarness.run(h, 2)
		expect(bar(late) < before).toBe(true)
	end)
end)

describe("Giant when nobody calms it", function()
	it("sneezes after 60 s, and nobody gets or loses anything", function()
		local _, first = PenSteps.seeded(h, FIRST, { coins = 70 })
		local _, carrier = PenSteps.seeded(h, SECOND, { coins = 70 })
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, first, "Bull", 1)
		ServerHarness.run(h, 6)
		GiantSteps.calm(h, first, false)
		CartSteps.capture(h, carrier)
		local rate = h.ctx.Trip.metersOf(carrier)[1].rate
		ServerHarness.run(h, Config.WakeSeconds)

		local seen = GiantSteps.view(h, first)
		expect(seen.ending).toBe("Sneezed")
		expect(seen.paid).toBeNil()
		expect(h.ctx.Wallet.balanceOf(first)).toBe(70)
		expect(h.ctx.Wallet.balanceOf(carrier)).toBe(70)
		if h.ctx.Trip.countOf(carrier) > 0 then
			expect(h.ctx.Trip.metersOf(carrier)[1].rate).toBe(rate)
		end
	end)
end)
