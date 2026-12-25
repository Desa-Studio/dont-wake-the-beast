--!strict
-- Tests for Trip, the help that takes no charge: one a minute, on the beast of another player (spec 010, Q).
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

local ANA, BEN = HelpSteps.ANA, HelpSteps.BEN

local h: ServerHarness.Harness
local ben: Player
local carrier: Session
local helper: Session

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	local _, first = HelpSteps.enter(h, ANA)
	carrier = first
	ben, helper = HelpSteps.enter(h, BEN)
	-- No bar runs out while a minute goes by.
	h.ctx.Trip.hold(carrier, "test", true)
	HelpSteps.carry(h, carrier)
	h.ctx.Hazards.Bumped:Fire(carrier, "ram")
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The player of `helper` calms the beast of ANA, which has something to raise, and how it was answered.
local function help(session: Session): Context.ActionResult
	h.ctx.Hazards.Bumped:Fire(carrier, "ram")
	local answer = ServerHarness.act(h, session, "CalmStart", { targetUserId = ANA })
	ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
	return answer
end

local function chargesOf(session: Session): number
	return h.ctx.Trip.calmChargesOf(session)
end

describe("Trip, the help that takes no charge", function()
	it("goes first, and the next ones take the charges", function()
		local left = {}
		for _ = 1, 3 do
			expect(help(helper).ok).toBe(true)
			table.insert(left, chargesOf(helper))
		end
		expect(left).toEqual({ 2, 1, 0 })
		expect(help(helper)).toEqual({ ok = false, code = "no_charges" })
	end)

	it("comes back in a minute, for who has no charge too", function()
		for _ = 1, 3 do
			help(helper)
		end
		ServerHarness.run(h, HelpConfig.FreeSeconds)
		expect(help(helper).ok).toBe(true)
		expect(chargesOf(helper)).toBe(0)
		expect(help(helper)).toEqual({ ok = false, code = "no_charges" })
	end)

	it("is not for the beast of the player", function()
		HelpSteps.carry(h, helper)
		h.ctx.Hazards.Bumped:Fire(helper, "ram")
		assert(ServerHarness.act(h, helper, "CalmStart", {}).ok, "expected a Calm")
		ServerHarness.run(h, TripConfig.CalmSeconds + 0.3)
		expect(chargesOf(helper)).toBe(1)
	end)
end)

describe("Trip, what does not touch the free help", function()
	it("is a help that stops halfway", function()
		assert(ServerHarness.act(h, helper, "CalmStart", { targetUserId = ANA }).ok, "expected it")
		ServerHarness.act(h, helper, "CalmCancel", {})
		help(helper)
		expect(chargesOf(helper)).toBe(2)
	end)

	it("is leaving and entering again", function()
		help(helper)
		h.players:leave(ben)
		local again, back = HelpSteps.enter(h, BEN)
		ServerHarness.run(h, 0.3)
		expect(ServerHarness.lastState(h, again, "freeHelp")).never.toBeNil()
		help(back)
		expect(chargesOf(back)).toBe(1)
	end)

	it("is told to the client, with when the next one is", function()
		expect(ServerHarness.lastState(h, ben, "freeHelp")).toBeNil()
		help(helper)
		local at = ServerHarness.lastState(h, ben, "freeHelp") :: number
		local left = at - h.clock:now()
		expect(left > HelpConfig.FreeSeconds - 1 and left <= HelpConfig.FreeSeconds).toBe(true)
	end)
end)
