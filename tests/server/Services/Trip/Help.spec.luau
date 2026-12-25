--!strict
-- Tests for Trip/Help: what the two players hear when one calms the beast of the other, and what it pays
-- (spec 009, B).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local SPECIES = "meadow_common"
-- Where the players stand, far from every plot: each one 6 studs further along x.
local MEADOW = Vector3.new(0, 3, -200)
local SPACING = 6
-- Who carries, who helps, and one more who carries. The doubles call them Kid1, Kid2 and Kid3.
local ANA, BEN, CAM = 8000000001, 8000000002, 8000000003
-- A bar that is restless, and not at its last moment.
local RESTLESS = 25
-- More than what the state takes to go to the client.
local SEND_SECONDS = 0.3

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function spotOf(userId: number): Vector3
	return MEADOW + Vector3.new((userId % 10) * SPACING, 0, 0)
end

local function enter(userId: number): (Player, Session)
	return ServerHarness.enter(h, userId, spotOf(userId))
end

-- The player of `session` captures a new beast and its bar gets to `value`.
local function carryAt(session: Session, value: number)
	local at = spotOf(session.userId) + Vector3.new(0, 0, 2)
	local args = { beastId = h.ctx.Beasts.spawn(SPECIES, at) }
	assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", args).ok, "expected a capture")
	local bar = h.ctx.Trip.metersOf(session)[1]
	ServerHarness.run(h, (SleepRules.meterAt(bar, h.clock:now()) - value) / bar.rate)
end

local function start(helper: Session, targetUserId: number)
	local args = { targetUserId = targetUserId }
	assert(ServerHarness.act(h, helper, "CalmStart", args).ok, "expected a Calm")
end

-- The player of `helper`, with a charge, calms the beast of `targetUserId`.
local function help(helper: Session, targetUserId: number)
	h.ctx.Trip.refillCalm(helper)
	start(helper, targetUserId)
	ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
end

-- The notices of `kind` the client of `player` got.
local function notices(player: Player, kind: string): { any }
	local found = {}
	for _, notice: any in h.notices[player] or {} do
		if notice.kind == kind then
			table.insert(found, notice)
		end
	end
	return found
end

describe("Trip, a player who helps", function()
	it("is thanked and paid, and who carries the beast hears who it was", function()
		local ana, carrier = enter(ANA)
		local ben, helper = enter(BEN)
		carryAt(carrier, RESTLESS)
		help(helper, ANA)
		expect(notices(ben, "thanked")).toEqual({ { kind = "thanked", name = "Kid1", coins = 20 } })
		expect(notices(ana, "helped")).toEqual({
			{ kind = "helped", name = "Kid2", isLast = false },
		})
		expect({ h.ctx.Wallet.balanceOf(helper), h.ctx.Wallet.balanceOf(carrier) }).toEqual({
			20,
			0,
		})
		-- And the goal of helping a friend is done (CrossCutting/Goals), for that one alone.
		local helped = assert(helper.profile, "expected a profile").goalTally.big
		local carried = assert(carrier.profile, "expected a profile").goalTally.big
		expect({ helped, carried }).toEqual({ { helped = true }, {} } :: { any })
	end)

	it("is thanked with no coins for a beast that slept well", function()
		local _, carrier = enter(ANA)
		local ben, helper = enter(BEN)
		carryAt(carrier, 60)
		help(helper, ANA)
		expect(notices(ben, "thanked")).toEqual({ { kind = "thanked", name = "Kid1", coins = 0 } })
		expect(h.ctx.Wallet.balanceOf(helper)).toBe(0)
	end)

	it("saves it at the last moment, which only who carries it reads", function()
		local ana, carrier = enter(ANA)
		local ben, helper = enter(BEN)
		carryAt(carrier, 5)
		help(helper, ANA)
		expect(notices(ana, "helped")[1].isLast).toBe(true)
		expect({ #notices(ana, "saved"), #notices(ben, "saved") }).toEqual({ 0, 0 })
	end)

	it("hears nothing of a Calm of their own", function()
		local ana, carrier = enter(ANA)
		carryAt(carrier, RESTLESS)
		assert(ServerHarness.act(h, carrier, "CalmStart", {}).ok, "expected a Calm")
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect({ #notices(ana, "thanked"), #notices(ana, "helped") }).toEqual({ 0, 0 })
		expect(h.ctx.Wallet.balanceOf(carrier)).toBe(0)
	end)
end)

describe("Trip, how often helping pays", function()
	-- What the last help of `ben` paid.
	local function lastPaid(ben: Player): number
		local all = notices(ben, "thanked")
		return all[#all].coins
	end

	-- Lets the bar of `session` fall to RESTLESS again.
	local function fall(session: Session)
		local bar = h.ctx.Trip.metersOf(session)[1]
		ServerHarness.run(h, (SleepRules.meterAt(bar, h.clock:now()) - RESTLESS) / bar.rate)
	end

	it("is once for the same player, and again for another", function()
		local _, first = enter(ANA)
		local ben, helper = enter(BEN)
		local _, second = enter(CAM)
		carryAt(first, RESTLESS)
		help(helper, ANA)
		fall(first)
		help(helper, ANA)
		expect({ #notices(ben, "thanked"), lastPaid(ben) }).toEqual({ 2, 0 })
		carryAt(second, RESTLESS)
		help(helper, CAM)
		expect(lastPaid(ben)).toBe(20)
	end)

	it("does not start over for who leaves and comes back", function()
		local _, carrier = enter(ANA)
		local ben, helper = enter(BEN)
		carryAt(carrier, RESTLESS)
		help(helper, ANA)
		h.players:leave(ben)
		local again, back = enter(BEN)
		fall(carrier)
		help(back, ANA)
		expect(lastPaid(again)).toBe(0)
	end)
end)

describe("Trip, a player who is helped", function()
	it("knows by whom, from when it begins until it ends", function()
		local ana, carrier = enter(ANA)
		local _, helper = enter(BEN)
		carryAt(carrier, RESTLESS)
		local endsAt = h.clock:now() + TripConfig.CalmSeconds
		start(helper, ANA)
		ServerHarness.run(h, SEND_SECONDS)
		local view = ServerHarness.lastState(h, ana, "helper")
		expect(view).toEqual({ name = "Kid2", endsAt = endsAt })
		ServerHarness.act(h, helper, "CalmCancel", {})
		ServerHarness.run(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, ana, "helper")).toBeNil()
	end)

	it("knows that nobody does once the one who helped is gone", function()
		local ana, carrier = enter(ANA)
		local ben, helper = enter(BEN)
		carryAt(carrier, RESTLESS)
		start(helper, ANA)
		ServerHarness.run(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, ana, "helper")).never.toBeNil()
		h.players:leave(ben)
		ServerHarness.run(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, ana, "helper")).toBeNil()
	end)
end)

describe("Trip, a player who is helped and walks, or by two", function()
	it("may walk a little before they stop", function()
		local ana, carrier = enter(ANA)
		local ben, helper = enter(BEN)
		carryAt(carrier, RESTLESS)
		start(helper, ANA)
		local step = HelpConfig.KeepStuds - SPACING - 1
		ServerHarness.moveTo(h, ana, spotOf(ANA) - Vector3.new(step, 0, 0))
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect(#notices(ben, "thanked")).toBe(1)
	end)

	it("still has the other one when one of two stops", function()
		local ana, carrier = enter(ANA)
		local _, first = enter(BEN)
		local _, second = ServerHarness.enter(h, CAM, spotOf(ANA) - Vector3.new(SPACING, 0, 0))
		carryAt(carrier, RESTLESS)
		start(first, ANA)
		start(second, ANA)
		ServerHarness.act(h, first, "CalmCancel", {})
		ServerHarness.run(h, SEND_SECONDS)
		local view: any = ServerHarness.lastState(h, ana, "helper")
		expect(view.name).toBe("Kid3")
	end)
end)
