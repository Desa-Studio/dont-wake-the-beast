--!strict
-- Tests for the first mother a player meets, which teaches and takes nothing, and for two players with one each
-- (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Guards)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local Steps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 8000000001
local RARE = "meadow_rare"
local MEADOW, TRAINED = Steps.MEADOW, Steps.TRAINED

local h: ServerHarness.Harness

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- A player who never met a mother takes a Rare of Meadow.
local function meet(): (Player, Session)
	local player, session = ServerHarness.enter(h, USER_ID, MEADOW)
	h.ctx.Treadmill.addSpeed(session, TRAINED)
	Steps.capture(h, session, RARE)
	return player, session
end

describe("Guards the first time", function()
	it("come whatever chance says, and a bite takes nothing", function()
		h = Steps.boot(0.001)
		local player, session = meet()
		expect(Steps.told(h, player)).toEqual({ "first" })
		local bar = h.ctx.Trip.metersOf(session)[1]
		Steps.runUntil(h, "Leave", 25)

		expect(Steps.sleepOf(h, session)).toBeCloseTo(SleepRules.meterAt(bar, h.clock:now()), 4)
		-- They feel it all the same, and only once; and that was their first.
		local bites = 0
		for _, notice in h.notices[player] do
			bites += if (notice :: { kind: string }).kind == "bump" then 1 else 0
		end
		expect(bites).toBe(1)
		expect(assert(session.profile, "expected a profile").metMom).toBe(true)
	end)
end)

describe("Guards that count as the first", function()
	it("count though they let the beast go as soon as she ran", function()
		h = Steps.boot(0.001)
		local _, session = meet()
		Steps.runUntil(h, "Run", 5)
		ServerHarness.step(h, Config.CheckSeconds)
		h.ctx.Trip.cancel(session)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(assert(session.profile, "expected a profile").metMom).toBe(true)
	end)

	it("count once she ran after them, and not when they let the beast go before", function()
		h = Steps.boot(0.001)
		local _, session = meet()
		local profile = assert(session.profile, "expected a profile")
		h.ctx.Trip.cancel(session)
		ServerHarness.step(h, Config.CheckSeconds)
		expect(profile.metMom).toBeNil()

		Steps.capture(h, session, RARE)
		Steps.getAway(h, session)
		expect(profile.metMom).toBe(true)
		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, Config.LeaveSeconds + 0.4)
		h.ctx.Movement.teleport(session, CFrame.new(MEADOW))
		ServerHarness.step(h, Config.CheckSeconds)
		Steps.capture(h, session, RARE)
		expect(#Steps.guards(h)).toBe(0)
	end)
end)

describe("Guards after two players", function()
	it("run each after their own, and only that one is told, bitten and paid", function()
		h = Steps.boot()
		local first, one = Steps.take(h, USER_ID, RARE)
		local second, other = Steps.take(h, USER_ID + 1, RARE)
		h.ctx.Movement.teleport(other, CFrame.new(40, 3, -100))
		expect(#Steps.guards(h)).toBe(2)
		local before, coins = h.ctx.Wallet.balanceOf(one), h.ctx.Wallet.balanceOf(other)
		Steps.runUntil(h, "Sit", 20)

		expect(h.notices[first]).toContainEqual({ kind = "bump", hazard = "guard" })
		expect(h.notices[second]).never.toContainEqual({ kind = "bump", hazard = "guard" })
		ServerHarness.run(h, Config.CleanSeconds + 1)
		h.ctx.Movement.teleport(other, CFrame.new(40, 3, -50))
		ServerHarness.step(h, Config.CheckSeconds)
		expect(Steps.told(h, first)).toEqual({ "woke" })
		expect(Steps.told(h, second)).toEqual({ "woke", "outran" })
		expect(h.ctx.Wallet.balanceOf(other) > coins).toBe(true)
		expect(h.ctx.Wallet.balanceOf(one)).toBe(before)
	end)
end)
