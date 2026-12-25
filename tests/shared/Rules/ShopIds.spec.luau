--!strict
-- Tests for ShopIds: each universe sells with its own ids.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevTools = require(ReplicatedStorage.Shared.Config.DevTools)
local ShopIds = require(ReplicatedStorage.Shared.Rules.ShopIds)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local ROW = table.freeze({ TestId = 101, LiveId = 202 })

describe("ShopIds.of", function()
	it("gives the test universe its own id", function()
		expect(ShopIds.of(ROW, DevTools.TestUniverseId)).toBe(101)
	end)

	it("gives any other published universe the one of the real game", function()
		expect(ShopIds.of(ROW, DevTools.TestUniverseId + 1)).toBe(202)
	end)

	it(
		"gives a place that was never published, whose universe is 0, the one of the tests",
		function()
			expect(ShopIds.of(ROW, 0)).toBe(101)
		end
	)

	it("never lends the id of the other universe to one without it", function()
		expect(ShopIds.of({ TestId = 101, LiveId = 0 }, 7)).toBe(0)
		expect(ShopIds.of({ TestId = 0, LiveId = 202 }, DevTools.TestUniverseId)).toBe(0)
	end)
end)
