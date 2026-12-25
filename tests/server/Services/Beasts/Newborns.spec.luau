--!strict
-- Tests for Beasts, the newborn ones: nobody bumps into a beast that is not to be seen yet, and nobody is
-- left inside one that turns solid.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Births = require(ReplicatedStorage.Shared.Config.Births)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SPECIES = "meadow_common"
-- On the plaza, away from the beasts of Meadow and every plot.
local PLAZA = Vector3.new(0, 3, -40)
local AWAY = PLAZA + Vector3.new(30, 0, 0)
-- A little longer than the check of Beasts (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25
local USER = 8000000001
-- The longest a beast takes to be whole on the screen of who sees it come.
local LONGEST_BIRTH = Births.MostWaitSeconds + Births.GrowSeconds

local h: ServerHarness.Harness

local function bodyOf(id: string): BasePart
	local model = assert(h.root:FindFirstChild(id, true), "expected the model") :: Model
	return assert(model.PrimaryPart, "expected the body")
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Beasts newborn", function()
	it(
		"blocks nobody until it is whole on every screen, though it can be hit and touched",
		function()
			local body = bodyOf(h.ctx.Beasts.spawn(SPECIES, PLAZA))
			expect({ body.CanCollide, body.CanQuery, body.CanTouch }).toEqual({ false, true, true })
			-- A client hears of it a little late.
			ServerHarness.run(h, LONGEST_BIRTH + 0.3)
			expect(body.CanCollide).toBe(false)
			ServerHarness.run(h, 1)
			expect(body.CanCollide).toBe(true)
		end
	)

	it("waits for who stands in it to go, and turns solid then", function()
		local body = bodyOf(h.ctx.Beasts.spawn(SPECIES, PLAZA))
		local player = ServerHarness.enter(h, USER, PLAZA + Vector3.new(1, 0, 1))
		ServerHarness.run(h, 10)
		expect(body.CanCollide).toBe(false)
		ServerHarness.moveTo(h, player, AWAY)
		ServerHarness.step(h, CYCLE_SECONDS)
		expect(body.CanCollide).toBe(true)
	end)

	it("waits for who runs at it, whom the server sees a little behind", function()
		local body = bodyOf(h.ctx.Beasts.spawn(SPECIES, PLAZA))
		ServerHarness.enter(h, USER, PLAZA + Vector3.new(0, 0, 8))
		ServerHarness.run(h, 10)
		expect(body.CanCollide).toBe(false)
	end)

	it("stays solid once it is so, whoever comes near", function()
		local body = bodyOf(h.ctx.Beasts.spawn(SPECIES, PLAZA))
		ServerHarness.run(h, 4)
		ServerHarness.enter(h, USER, PLAZA + Vector3.new(4, 0, 0))
		ServerHarness.run(h, 1)
		expect(body.CanCollide).toBe(true)
	end)
end)

describe("Beasts newborn and taken", function()
	it("never turns solid in the arms of who took it, nor once they lose it", function()
		local id = h.ctx.Beasts.spawn(SPECIES, PLAZA)
		local body = bodyOf(id)
		h.ctx.Beasts.apply(id, "Captured")
		ServerHarness.run(h, 4)
		expect(body.CanCollide).toBe(false)
		h.ctx.Beasts.release(id, PLAZA, USER, nil)
		ServerHarness.run(h, 4)
		expect(body.CanCollide).toBe(false)
	end)
end)
