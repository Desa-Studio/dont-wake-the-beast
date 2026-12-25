--!strict
-- Tests for Trip, a Calm asked for before its player stops: each press while they brake asks for it again, and
-- it begins once they stand (spec 005).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

local ANA = HelpSteps.ANA
local FRAME_SECONDS = 1 / 60
-- Studs per second of who runs.
local PACE = 14

local h: ServerHarness.Harness
local player: Player
local session: Session

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	player, session = HelpSteps.enter(h, ANA)
	HelpSteps.carry(h, session)
	HelpSteps.fallTo(h, session, 60)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Runs for `seconds` pressing at each of `presses`, seconds since the start, and stops. Returns the answers.
local function runPressing(seconds: number, presses: { number }): { boolean }
	local answers, nextPress = {}, 1
	-- They were running already.
	for frame = -2, math.round(seconds / FRAME_SECONDS) do
		local at = HelpSteps.spotOf(ANA) + Vector3.new(frame * PACE * FRAME_SECONDS, 0, 0)
		ServerHarness.moveTo(h, player, at)
		ServerHarness.step(h, FRAME_SECONDS)
		local press = presses[nextPress]
		if press and frame * FRAME_SECONDS >= press then
			table.insert(answers, ServerHarness.act(h, session, "CalmStart", {}).ok)
			nextPress += 1
		end
	end
	return answers
end

-- Whether a Calm goes on half a second later, and ends with a single charge spent.
local function isCalmed(): boolean
	ServerHarness.run(h, 0.5)
	local isHeld = h.ctx.Trip.metersOf(session)[1].rate == 0
	ServerHarness.run(h, 4)
	return isHeld and h.ctx.Trip.calmChargesOf(session) == 1
end

describe("Trip, a Calm asked for before stopping", function()
	it("begins for who pressed once and stopped 1.3 seconds later", function()
		expect(runPressing(1.3, { 0 })).toEqual({ true })
		expect(isCalmed()).toBe(true)
	end)

	it("begins for who holds the button and stops 2.5 seconds later", function()
		expect(runPressing(2.5, { 0, 0.6, 1.2, 1.8, 2.4 })).toEqual({ true, true, true, true, true })
		expect(isCalmed()).toBe(true)
	end)

	it("begins once for who presses three times while they brake", function()
		expect(runPressing(0.6, { 0, 0.2, 0.4 })).toEqual({ true, true, true })
		local bar = h.ctx.Trip.metersOf(session)[1]
		expect(SleepRules.meterAt(bar, h.clock:now()) < 60).toBe(true)
		expect(isCalmed()).toBe(true)
	end)
end)
