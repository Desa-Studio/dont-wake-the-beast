--!strict
-- Tests for what a rebirth keeps (spec, D21, D73): the beasts, the pen size and a drink that runs;
-- the pen goes on making coins at the rate without Feeder; and the Calm charges go back to what a
-- Calm Kit at level 0 gives. Also the Calm Kit itself: a level bought gives a charge at once,
-- never above CalmChargesMax (sprint 3 leftover).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
-- What the three levels of the Calm Kit cost together (Config/Upgrades).
local CALM_KIT_PRICES = 150 + 600 + 2400

local h: ServerHarness.Harness

local profileOf = RebirthSteps.profileOf

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Rebirth keeps", function()
	it("keeps the beasts, the pen size and a running drink", function()
		local player, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		local beasts = RebirthSteps.copy(profileOf(session).beasts)
		local drinkUntil = profileOf(session).drinkUntil
		local drinkState = ServerHarness.lastState(h, player, "drinkUntil")

		expect(RebirthSteps.act(h, session, "Rebirth").ok).toBe(true)

		expect(#profileOf(session).beasts).toBe(12)
		expect(profileOf(session).beasts).toEqual(beasts)
		expect(h.ctx.Pen.capacityOf(session)).toBe(20)
		expect(ServerHarness.lastState(h, player, "penCapacity")).toBe(20)
		expect(profileOf(session).drinkUntil).toBe(drinkUntil)
		expect(drinkState).never.toBeNil()
		expect(ServerHarness.lastState(h, player, "drinkUntil")).toBe(drinkState)
	end)

	it("keeps the beast that sleeps in the Dream Bed asleep until its hour", function()
		local _, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		local args = { index = 1, species = profileOf(session).beasts[1].species, on = true }
		expect(ServerHarness.act(h, session, "DreamBed", args).ok).toBe(true)
		local before = h.ctx.Pen.bedOf(session)

		expect(RebirthSteps.act(h, session, "Rebirth").ok).toBe(true)

		expect(before).never.toBeNil()
		expect(h.ctx.Pen.bedOf(session)).toEqual(before)
	end)

	it("keeps the pen making coins at the rate without Feeder", function()
		local player, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		-- 11 Commons at 1 and a Golden at 2: 13 a second, times 1.3 with Feeder 3.
		expect(PenSteps.uncollected(h, player).rate).toBeCloseTo(16.9)

		RebirthSteps.act(h, session, "Rebirth")

		expect(PenSteps.uncollected(h, player).rate).toBeCloseTo(13)
		expect(h.ctx.Pen.rateOf(session)).toBeCloseTo(13)
	end)
end)

describe("Upgrades.restore", function()
	it("throws for a level the upgrade does not have, before it writes any", function()
		local _, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		local before = RebirthSteps.copy(profileOf(session).upgrades)
		local levels = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 9 }

		expect(function()
			h.ctx.Upgrades.restore(session, levels)
		end).toThrow("Suspension")

		expect(profileOf(session).upgrades).toEqual(before)
	end)
end)

describe("Calm Kit", function()
	it(
		"a Calm Kit bought gives a charge at once, never above 5, and a rebirth brings them to 2",
		function()
			local upgrades =
				{ Pen = 2, Feeder = 3, CalmKit = 0, SoftGrip = 2, Cage = 0, Suspension = 0 }
			local fields = { speed = 2000, coins = 20000 + CALM_KIT_PRICES, upgrades = upgrades }
			local player, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h, fields))
			expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
			local charges = {}
			for _ = 1, 3 do
				RebirthSteps.act(h, session, "BuyUpgrade", { name = "CalmKit" })
				table.insert(charges, h.ctx.Trip.calmChargesOf(session))
			end
			expect(charges).toEqual({ 3, 4, 5 })
			expect(ServerHarness.lastState(h, player, "calmCharges")).toBe(5)

			expect(RebirthSteps.act(h, session, "Rebirth").ok).toBe(true)

			expect(h.ctx.Trip.calmChargesOf(session)).toBe(2)
			expect(ServerHarness.lastState(h, player, "calmCharges")).toBe(2)
		end
	)
end)
