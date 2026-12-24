--!strict
-- Tests for Night: it tells the server when each night falls and when each dawn comes, once each, and
-- moves the clock of the night ahead for a trial (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
-- One step long enough for PlayerStateSync to send what changed.
local SEND_SECONDS = 0.2

local h: ServerHarness.Harness
-- What the service told since the boot: "fell 4", "dawned 4".
local told: { string }

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({
		modules = { "PlayerSession", "PlayerStateSync", "Persistence", "Night" },
	})
	told = {}
	h.ctx.Night.Fell:Connect(function(index)
		table.insert(told, `fell {index}`)
	end)
	h.ctx.Night.Dawned:Connect(function(index)
		table.insert(told, `dawned {index}`)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Lets the clock get to `at` in one frame.
local function goTo(at: number)
	ServerHarness.step(h, at - h.clock:now())
end

-- When the first night after the boot starts and ends, and its number.
local function firstNight(): (number, number, number)
	local moment = NightRules.at(h.clock:now())
	return moment.startsAt, moment.endsAt, moment.index
end

describe("Night", function()
	it("tells that the night fell and that it dawned, once each", function()
		local startsAt, endsAt, index = firstNight()
		goTo(startsAt - 1)
		expect(told).toEqual({})
		expect(h.ctx.Night.isAsleep()).toBe(false)
		goTo(startsAt)
		goTo(startsAt + 5)
		expect(told).toEqual({ `fell {index}` })
		expect(h.ctx.Night.isAsleep()).toBe(true)
		goTo(endsAt)
		goTo(endsAt + 5)
		expect(told).toEqual({ `fell {index}`, `dawned {index}` })
		expect(h.ctx.Night.isAsleep()).toBe(false)
	end)

	it("tells both of a night that a slow frame went over", function()
		local _, endsAt, index = firstNight()
		goTo(endsAt + 30)
		expect(told).toEqual({ `fell {index}`, `dawned {index}` })
	end)

	it("tells nothing of the nights before the server started", function()
		ServerHarness.step(h, 1)
		expect(told).toEqual({})
	end)
end)

describe("Night on a trial", function()
	it("jumps ahead to a little before the next night of a kind, and tells every client", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		h.ctx.Night.jump("Golden")
		local moment = NightRules.at(h.ctx.Night.now())
		expect({ moment.kind, moment.phase }).toEqual({ "Golden", "Day" })
		expect(moment.startsAt - h.ctx.Night.now() <= 30).toBe(true)

		ServerHarness.step(h, SEND_SECONDS)
		local shift = ServerHarness.lastState(h, player, "nightShift") :: number
		expect(h.clock:now() + shift).toBeCloseTo(h.ctx.Night.now())
	end)

	it("jumps to a night that brings a Legendary", function()
		h.ctx.Night.jump("Legendary")
		expect(NightRules.bringsLegendary(NightRules.at(h.ctx.Night.now()).index)).toBe(true)
	end)

	it("tells the shift to a player who comes later, and nothing without one", function()
		local first = ServerHarness.enter(h, USER, SPAWN)
		ServerHarness.step(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, first, "nightShift")).toBeNil()
		h.ctx.Night.jump("Normal")
		local late = ServerHarness.enter(h, USER + 1, SPAWN)
		ServerHarness.step(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, late, "nightShift")).never.toBeNil()
	end)
end)
