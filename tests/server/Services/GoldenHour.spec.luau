--!strict
-- Tests for the Golden Hour on the server (spec 012, AS): it comes switched off, the live config turns it on and off
-- with the game running, and each client is told only whether there is one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Switches = require(ReplicatedStorage.Shared.Config.Switches)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER = 8000000001
local SPAWN = Vector3.new(0, 3, 0)
local KEY = Switches.Keys.GoldenHour
-- Long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.2

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function publish(raw: unknown)
	h.switches:publish(raw)
	ServerHarness.step(h, 0)
	ServerHarness.step(h, SEND_SECONDS)
end

local function told(player: Player): unknown
	return ServerHarness.lastState(h, player, "goldenHour")
end

-- Lets the clock get to the middle of the next hour, in one frame.
local function goToHour()
	local startsAt = GoldenHourRules.spanOf(h.clock:now())
	ServerHarness.step(h, startsAt + 1000 - h.clock:now())
end

describe("The Golden Hour on the server", function()
	it("is off as the game comes, and says nothing to anybody", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		goToHour()
		ServerHarness.step(h, SEND_SECONDS)
		expect(told(player)).toBeNil()
		local now = h.ctx.Night.now()
		expect(h.ctx.Night.mutationFactor()).toBe(NightRules.mutationFactor(now))
	end)

	it("turns on and off with the game running, also for who comes later", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		goToHour()
		publish({ [KEY] = true })
		local later = ServerHarness.enter(h, USER + 1, SPAWN)
		ServerHarness.step(h, SEND_SECONDS)
		expect({ told(player), told(later) }).toEqual({ true, true })
		expect(h.ctx.Night.mutationFactor()).toBe(Config.Factor)

		publish({})
		expect(told(player)).toBeNil()
		expect(h.ctx.Night.mutationFactor()).toBeLessThan(Config.Factor)
	end)

	it("is over for the beasts born after it", function()
		publish({ [KEY] = true })
		local _, endsAt = GoldenHourRules.spanOf(h.clock:now())
		ServerHarness.step(h, endsAt - h.clock:now())
		local now = h.ctx.Night.now()
		expect(h.ctx.Night.mutationFactor()).toBe(NightRules.mutationFactor(now))
	end)

	it("is tried without its switch, from a little before it begins", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		h.ctx.Night.jump("GoldenHour")
		ServerHarness.step(h, SEND_SECONDS)
		expect(told(player)).toBe(true)
		expect(GoldenHourRules.phaseAt(h.ctx.Night.now())).toBe("Soon")
		expect(GoldenHourRules.phaseAt(h.ctx.Night.now() + 30)).toBe("On")
	end)
end)
