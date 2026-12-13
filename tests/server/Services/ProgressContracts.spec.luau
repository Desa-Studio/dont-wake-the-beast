--!strict
-- Tests for the contracts of the sprint 4 services (R001-T046): Treadmill and Rebirth boot after
-- Trip, read what the profile holds, and Persistence.saveSoon saves. What each service does with
-- training and rebirths is tested by the tasks that fill them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local profileV3 = require(ReplicatedStorage.Tests.fixtures.ProfileV3)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 4601
local KEY = `Player_{USER_ID}`
local SPAWN = Vector3.new(0, 3, 0)

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Treadmill and Rebirth contracts", function()
	it("boots Treadmill and Rebirth with the other services", function()
		expect(h.ctx.Treadmill.name).toBe("Treadmill")
		expect(h.ctx.Rebirth.name).toBe("Rebirth")
	end)

	it("reads the Speed, the treadmill level and the rebirths from the profile", function()
		h.store:seed(KEY, profileV3())

		local _, session = ServerHarness.enter(h, USER_ID, SPAWN)

		expect(h.ctx.Treadmill.speedOf(session)).toBe(1234.5)
		expect(h.ctx.Treadmill.levelOf(session)).toBe(1)
		expect(h.ctx.Rebirth.rebirthsOf(session)).toBe(1)
	end)

	it("reads 0 of each while the profile is not loaded", function()
		local player = h.players:join(USER_ID)
		local session = assert(h.ctx.PlayerSession.get(player), "expected an open session")

		expect(h.ctx.Treadmill.speedOf(session)).toBe(0)
		expect(h.ctx.Treadmill.levelOf(session)).toBe(0)
		expect(h.ctx.Rebirth.rebirthsOf(session)).toBe(0)
	end)

	it("throws when the Speed to add is not a finite number above 0", function()
		local _, session = ServerHarness.enter(h, USER_ID, SPAWN)

		for _, amount in { 0, -5, 0 / 0, math.huge } do
			expect(function()
				h.ctx.Treadmill.addSpeed(session, amount)
			end).toThrow("amount")
		end
		expect(function()
			h.ctx.Treadmill.addSpeed(session, 1)
		end).never.toThrow()
	end)
end)

-- Only what holds once R001-T104 groups the saves: whether there is a profile to save.
describe("Persistence.saveSoon", function()
	it("takes a save for a session with a loaded profile", function()
		local _, session = ServerHarness.enter(h, USER_ID, SPAWN)

		expect(h.ctx.Persistence.saveSoon(session)).toBe(true)
	end)

	it("refuses a session whose profile is not loaded", function()
		local player = h.players:join(USER_ID)
		local session = assert(h.ctx.PlayerSession.get(player), "expected an open session")

		expect(h.ctx.Persistence.saveSoon(session)).toBe(false)
	end)
end)
