--!strict
-- Tests for Trip, a player who begins to help the same one and does not go through with it: after a few of those
-- they wait before they may begin again with that player (spec 009, B-D10).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local HelpSteps = require(ReplicatedStorage.Tests.server.Services.Trip.HelpSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local ANA, BEN, CAM = HelpSteps.ANA, HelpSteps.BEN, HelpSteps.CAM

local h: ServerHarness.Harness
local ana: Player
local ben: Player
local carrier: Session
local helper: Session

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	ana, carrier = HelpSteps.enter(h, ANA)
	ben, helper = HelpSteps.enter(h, BEN)
	-- No bar runs out while a minute goes by.
	h.ctx.Trip.hold(carrier, "test", true)
	HelpSteps.carry(h, carrier)
	h.ctx.Hazards.Bumped:Fire(carrier, "ram")
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function start(session: Session, target: number): boolean
	return ServerHarness.act(h, session, "CalmStart", { targetUserId = target }).ok
end

-- BEN begins to help ANA and, half a second later, takes a step and comes back.
local function cutShort()
	assert(start(helper, ANA), "expected a Calm")
	ServerHarness.run(h, 0.5)
	ServerHarness.moveTo(h, ben, HelpSteps.spotOf(BEN) + Vector3.new(0, 0, 2))
	ServerHarness.run(h, 0.3)
	ServerHarness.moveTo(h, ben, HelpSteps.spotOf(BEN))
	ServerHarness.run(h, 0.3)
end

-- ANA goes out of reach and back, while BEN stands and calms.
local function runAway()
	assert(start(helper, ANA), "expected a Calm")
	ServerHarness.run(h, 0.5)
	h.ctx.Movement.teleport(carrier, CFrame.new(HelpSteps.spotOf(ANA) + Vector3.new(0, 0, 60)))
	ServerHarness.run(h, 0.3)
	h.ctx.Movement.teleport(carrier, CFrame.new(HelpSteps.spotOf(ANA)))
	ServerHarness.run(h, 0.3)
end

describe("Trip, a help cut short by who gives it", function()
	it("may be begun again twice, and the third time makes them wait", function()
		for _ = 1, HelpConfig.CutsAllowed do
			cutShort()
		end
		local asked = h.ctx.Trip.calmChargesOf(helper)
		expect(start(helper, ANA)).toBe(false)
		ServerHarness.run(h, 0.3)
		expect(ServerHarness.lastState(h, ana, "helper")).toBeNil()
		local pauses = ServerHarness.lastState(h, ben, "helpPauses") :: { any }
		expect(#pauses).toBe(1)
		expect(pauses[1].userId).toBe(ANA)
		local left = pauses[1].at - h.clock:now()
		expect(left > HelpConfig.PauseSeconds - 2 and left <= HelpConfig.PauseSeconds).toBe(true)
		expect(h.ctx.Trip.calmChargesOf(helper)).toBe(asked)
	end)

	it("lets them help again after a while, and help others meanwhile", function()
		local _, other = HelpSteps.enter(h, CAM)
		h.ctx.Trip.hold(other, "test", true)
		HelpSteps.carry(h, other)
		h.ctx.Hazards.Bumped:Fire(other, "ram")
		for _ = 1, HelpConfig.CutsAllowed do
			cutShort()
		end
		expect({ start(helper, ANA), start(helper, CAM) }).toEqual({ false, true })
		ServerHarness.run(h, HelpConfig.PauseSeconds)
		expect(start(helper, ANA)).toBe(true)
	end)

	it("goes on waiting for who leaves and enters again", function()
		for _ = 1, HelpConfig.CutsAllowed do
			cutShort()
		end
		h.players:leave(ben)
		local again, back = HelpSteps.enter(h, BEN)
		ServerHarness.run(h, 0.3)
		expect(#(ServerHarness.lastState(h, again, "helpPauses") :: { any })).toBe(1)
		expect(start(back, ANA)).toBe(false)
	end)
end)

describe("Trip, a help cut short by who gets it, or done", function()
	it("does not count when the one who carries walks away", function()
		for _ = 1, HelpConfig.CutsAllowed + 1 do
			runAway()
		end
		expect(start(helper, ANA)).toBe(true)
	end)

	it("does not count when who helps steps after one that runs home", function()
		for lap = 1, HelpConfig.CutsAllowed + 1 do
			assert(start(helper, ANA), "expected a Calm")
			ServerHarness.run(h, 0.3)
			local ahead = Vector3.new(0, 0, lap * 10)
			h.ctx.Movement.teleport(carrier, CFrame.new(HelpSteps.spotOf(ANA) + ahead))
			ServerHarness.run(h, 0.3)
			h.ctx.Movement.teleport(helper, CFrame.new(HelpSteps.spotOf(BEN) + ahead))
			ServerHarness.run(h, 0.3)
		end
		expect(start(helper, ANA)).toBe(true)
	end)

	it("does not count when it is far from the one before", function()
		for _ = 1, HelpConfig.CutsAllowed + 1 do
			cutShort()
			ServerHarness.run(h, HelpConfig.CutsSeconds / 2)
		end
		expect(start(helper, ANA)).toBe(true)
	end)
end)

describe("Trip, two who help at once", function()
	it("takes nothing from the second one when nothing is left to raise", function()
		local cam, third = HelpSteps.enter(h, CAM)
		ServerHarness.moveTo(h, cam, HelpSteps.spotOf(ANA) + Vector3.new(0, 0, 5))
		ServerHarness.run(h, 0.3)
		expect(start(helper, ANA)).toBe(true)
		ServerHarness.run(h, 0.5)
		expect(start(third, ANA)).toBe(true)
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.5)
		expect(h.ctx.Trip.metersOf(carrier)[1].value).toBe(100)
		ServerHarness.run(h, 0.3)
		expect(ServerHarness.lastState(h, ben, "freeHelp")).never.toBeNil()
		expect(ServerHarness.lastState(h, cam, "freeHelp")).toBeNil()
		expect(h.ctx.Trip.calmChargesOf(third)).toBe(TripConfig.CalmCharges)
		expect(#HelpSteps.notices(h, cam, "thanked")).toBe(0)
	end)
end)
