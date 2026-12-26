--!strict
-- Tests for Trip, the helps of one player to another that come to nothing: after a few of them the next ones say
-- nothing to who carries the beast, and are worth the same (spec 012, AM).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local HelpConfig = require(ReplicatedStorage.Shared.Config.Help)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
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

-- The player of `session`, beside ANA, begins to help her and lets go, until their helps are quiet.
local function giveUp(session: Session)
	for _ = 1, HelpConfig.MissesAllowed do
		assert(start(session, ANA), "expected a Calm")
		ServerHarness.run(h, 0.5)
		ServerHarness.act(h, session, "CalmCancel", {})
		ServerHarness.run(h, 0.5)
	end
end

-- Has no bar run out while a minute goes by.
local function holdBars()
	h.ctx.Trip.hold(carrier, "test", true)
end

-- Whether the bar of ANA falls on her screen, which is what the HUD tells her of a danger by.
local function isFalling(): boolean
	ServerHarness.run(h, 0.2)
	local trip = ServerHarness.lastState(h, ana, "trip") :: { any }
	return trip[1].rate > 0
end

-- How much the bar of ANA holds now for the server.
local function meter(): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(carrier)[1], h.clock:now())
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
		holdBars()
		for _ = 1, HelpConfig.MissesAllowed do
			cutShort()
		end
		ServerHarness.run(h, HelpConfig.MissesSeconds)
		expect(tryHelp()).toEqual({ true, true })
	end)

	it("are told each time when they are far from one another", function()
		holdBars()
		for _ = 1, HelpConfig.MissesAllowed + 1 do
			cutShort()
			ServerHarness.run(h, HelpConfig.MissesSeconds / 2)
		end
		expect(tryHelp()).toEqual({ true, true })
	end)

	it("count when who helps leaves in the middle, also once they are back", function()
		for _ = 1, HelpConfig.MissesAllowed - 1 do
			cutShort()
		end
		assert(start(helper, ANA), "expected a Calm")
		ServerHarness.run(h, 0.5)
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

	it(
		"leaves the bar falling on the screen of who carries it, as one with a word does not",
		function()
			expect(start(helper, ANA)).toBe(true)
			expect(isFalling()).toBe(true)
			stepOut()
			local _, third = HelpSteps.enter(h, CAM)
			h.ctx.Movement.teleport(third, CFrame.new(HelpSteps.spotOf(ANA) + Vector3.new(0, 0, 5)))
			ServerHarness.run(h, 0.3)
			expect(start(third, ANA)).toBe(true)
			expect(isFalling()).toBe(false)
		end
	)

	it("raises the bar, which lost nothing, and thanks both; the next one is told again", function()
		HelpSteps.fallTo(h, carrier, 40)
		local before = meter()
		expect(tryHelp()).toEqual({ true, false })
		ServerHarness.run(h, TripConfig.CalmSeconds)
		expect(math.abs(meter() - (before + TripConfig.CalmGain)) < 2).toBe(true)
		expect(#HelpSteps.notices(h, ben, "thanked")).toBe(1)
		expect(#HelpSteps.notices(h, ana, "helped")).toBe(1)
		expect(isFalling()).toBe(true)

		h.ctx.Hazards.Bumped:Fire(carrier, "ram")
		expect(tryHelp()).toEqual({ true, true })
	end)
end)

describe("Trip, a help without a word at the last moment", function()
	beforeEach(function()
		for _ = 1, HelpConfig.MissesAllowed do
			cutShort()
		end
	end)

	it("saves a beast that would have woken up before it is done", function()
		HelpSteps.fallTo(h, carrier, 2)
		expect(start(helper, ANA)).toBe(true)
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect(meter() > 30).toBe(true)
	end)

	it("never shows it awake while it goes on, for it is not", function()
		HelpSteps.fallTo(h, carrier, 2)
		assert(start(helper, ANA), "expected a Calm")
		for _ = 1, math.floor(TripConfig.CalmSeconds / 0.1) do
			ServerHarness.run(h, 0.1)
			local shown = (ServerHarness.lastState(h, ana, "trip") :: { any })[1]
			expect(SleepRules.meterAt(shown, h.clock:now()) > 0).toBe(true)
		end
	end)

	it("takes from the bar what it showed when it is cut short, and not a jump", function()
		assert(start(helper, ANA), "expected a Calm")
		ServerHarness.run(h, 1)
		local shown = (ServerHarness.lastState(h, ana, "trip") :: { any })[1]
		ServerHarness.act(h, helper, "CalmCancel", {})
		expect(math.abs(meter() - SleepRules.meterAt(shown, h.clock:now())) < 0.5).toBe(true)
	end)
end)

describe("Trip, a help without a word and the others", function()
	beforeEach(function()
		for _ = 1, HelpConfig.MissesAllowed do
			cutShort()
		end
	end)

	it("is told as ever to another one the same player helps", function()
		local cam, other = HelpSteps.enter(h, CAM)
		HelpSteps.carry(h, other)
		h.ctx.Hazards.Bumped:Fire(other, "ram")
		expect(start(helper, CAM)).toBe(true)
		ServerHarness.run(h, 0.2)
		expect(ServerHarness.lastState(h, cam, "helper")).never.toBeNil()
	end)

	it("shows the bar where it will be when one of two is done and the other goes on", function()
		local _, third = HelpSteps.enter(h, CAM)
		h.ctx.Movement.teleport(third, CFrame.new(HelpSteps.spotOf(ANA) + Vector3.new(0, 0, 5)))
		ServerHarness.run(h, 0.3)
		giveUp(third)
		HelpSteps.fallTo(h, carrier, 40)
		assert(start(helper, ANA), "expected a Calm")
		ServerHarness.run(h, 1.2)
		assert(start(third, ANA), "expected a Calm")
		ServerHarness.run(h, TripConfig.CalmSeconds - 1.2 + 0.5)
		expect(#HelpSteps.notices(h, ben, "thanked")).toBe(1)

		local shown = (ServerHarness.lastState(h, ana, "trip") :: { any })[1]
		local seen = SleepRules.meterAt(shown, h.clock:now())
		ServerHarness.act(h, third, "CalmCancel", {})
		expect(math.abs(seen - meter()) < 0.2).toBe(true)
	end)

	it("leaves the word to another one who helps, also at once", function()
		local cam, third = HelpSteps.enter(h, CAM)
		ServerHarness.moveTo(h, cam, HelpSteps.spotOf(ANA) + Vector3.new(0, 0, 5))
		ServerHarness.run(h, 0.3)
		expect(start(third, ANA)).toBe(true)
		expect(helperShown().name).toBe("Kid3")
		expect(start(helper, ANA)).toBe(true)
		expect(helperShown().name).toBe("Kid3")
		ServerHarness.act(h, third, "CalmCancel", {})
		expect(helperShown()).toBeNil()
		expect(isFalling()).toBe(true)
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
