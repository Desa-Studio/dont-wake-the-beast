--!strict
-- Tests for Trip, the helps of one player to another that come to nothing: after a few of them the next ones say
-- nothing to who carries the beast, and are worth the same (spec 012, AM).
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

-- BEN takes a step out of the help he gives, and comes back.
local function stepOut()
	ServerHarness.moveTo(h, ben, HelpSteps.spotOf(BEN) + Vector3.new(0, 0, 2))
	ServerHarness.run(h, 0.3)
	ServerHarness.moveTo(h, ben, HelpSteps.spotOf(BEN))
	ServerHarness.run(h, 0.3)
end

-- BEN begins to help ANA and, half a second later, steps out of it.
local function cutShort()
	assert(start(helper, ANA), "expected a Calm")
	ServerHarness.run(h, 0.5)
	stepOut()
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

-- What the screen of ANA knows of who helps now.
local function helperShown(): any
	ServerHarness.run(h, 0.2)
	return ServerHarness.lastState(h, ana, "helper")
end

-- Whether BEN begins to help ANA, and whether she is told.
local function tryHelp(): { boolean }
	return { start(helper, ANA), helperShown() ~= nil }
end

describe("Trip, the helps that come to nothing", function()
	it("are told to who carries the beast, and after three of them no more", function()
		for _ = 1, HelpConfig.MissesAllowed do
			expect(tryHelp()).toEqual({ true, true })
			stepOut()
		end
		expect(tryHelp()).toEqual({ true, false })
	end)

	it("count the same when it is the other one who walks away", function()
		for _ = 1, HelpConfig.MissesAllowed do
			runAway()
		end
		expect(tryHelp()).toEqual({ true, false })
	end)

	it("are told again a while after the last one", function()
		for _ = 1, HelpConfig.MissesAllowed do
			cutShort()
		end
		ServerHarness.run(h, HelpConfig.MissesSeconds)
		expect(tryHelp()).toEqual({ true, true })
	end)

	it("are told each time when they are far from one another", function()
		for _ = 1, HelpConfig.MissesAllowed + 1 do
			cutShort()
			ServerHarness.run(h, HelpConfig.MissesSeconds / 2)
		end
		expect(tryHelp()).toEqual({ true, true })
	end)

	it("go on without a word for who leaves and enters again", function()
		for _ = 1, HelpConfig.MissesAllowed do
			cutShort()
		end
		h.players:leave(ben)
		ben, helper = HelpSteps.enter(h, BEN)
		expect(tryHelp()).toEqual({ true, false })
	end)
end)

describe("Trip, a help without a word", function()
	beforeEach(function()
		for _ = 1, HelpConfig.MissesAllowed do
			cutShort()
		end
	end)

	it("raises the bar and thanks both, and the next one is told again", function()
		local before = h.ctx.Trip.metersOf(carrier)[1].value
		expect(tryHelp()).toEqual({ true, false })
		ServerHarness.run(h, TripConfig.CalmSeconds)
		expect(h.ctx.Trip.metersOf(carrier)[1].value > before).toBe(true)
		expect(#HelpSteps.notices(h, ben, "thanked")).toBe(1)
		expect(#HelpSteps.notices(h, ana, "helped")).toBe(1)

		h.ctx.Hazards.Bumped:Fire(carrier, "ram")
		expect(tryHelp()).toEqual({ true, true })
	end)

	it("leaves the word to another one who helps, also at once", function()
		local cam, third = HelpSteps.enter(h, CAM)
		ServerHarness.moveTo(h, cam, HelpSteps.spotOf(ANA) + Vector3.new(0, 0, 5))
		ServerHarness.run(h, 0.3)
		expect(start(third, ANA)).toBe(true)
		expect(helperShown().name).toBe("Kid3")
		expect(start(helper, ANA)).toBe(true)
		expect(helperShown().name).toBe("Kid3")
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
