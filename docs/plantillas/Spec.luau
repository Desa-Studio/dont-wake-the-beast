--!strict
-- Template for tests/<mirror of src>/<Name>.spec.luau. Run one file with
-- `jest-roblox --testPathPattern <Name>` and watch it fail before writing the module.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
-- Decide: the module under test, by its path in the place.
local ExampleRules = require(ReplicatedStorage.Shared.Rules.ExampleRules)
-- Decide: which hand-made doubles the test needs (tests/fakes/): FakeClock, FakePlayers...
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)

-- Decide: a service or controller keeps its state in the module, so its spec loads a fresh copy
-- for every test and boots it the way Main does, with fakes as dependencies and as peers:
--     local Example: Context.ExampleService
--     beforeEach(function()
--         jest.resetModules()
--         Example = require(ServerScriptService.Server.Services.Example)
--     end)
--     Lifecycle.run({ Example }, { players = FakePlayers.new():asService() })
-- A module required at the top of the file is not the copy the fresh service requires: read
-- shared state such as `Log.counter` from a copy required after `jest.resetModules()`.
-- See tests/server/Services/PlayerSession.spec.luau.

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("ExampleRules", function()
	-- Decide: one behavior per test, named by what the player or the caller observes.
	it("doubles a value", function()
		expect(ExampleRules.double(4)).toBe(8)
	end)

	-- Decide: randomness is a seeded Random, so the test always sees the same roll.
	it("reports a doubled roll when the chance is certain", function()
		local roll = ExampleRules.roll(Random.new(1), 1)

		expect(roll.doubled).toBe(true)
		expect(roll.value).toBe(2)
	end)

	-- Decide: time is a FakeClock the test advances; nothing waits.
	it("reads time from the clock it is given", function()
		local clock = FakeClock.new(100)

		clock:advance(5)

		expect(clock:now()).toBe(105)
	end)
end)
