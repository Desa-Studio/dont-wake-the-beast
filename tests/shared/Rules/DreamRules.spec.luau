--!strict
-- Tests for DreamRules (spec 010, P): who may sleep in the Dream Bed, how long, and how big it wakes up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local MINUTE, HOUR = 60, 3600
local NOW = 1700000000

local function beast(size: any, wakesAt: number?, species: string?): Economy.PenEntry
	return {
		species = species or "meadow_common",
		mutation = "Golden",
		size = size,
		wakesAt = wakesAt,
	}
end

describe("DreamRules.seconds", function()
	it(
		"lets the first two dreams end while the player is still there, and the rest take the night",
		function()
			local spans = {}
			for done = 0, 4 do
				table.insert(spans, DreamRules.seconds(done))
			end
			expect(spans).toEqual({ 10 * MINUTE, HOUR, 8 * HOUR, 8 * HOUR, 8 * HOUR })
		end
	)
end)

describe("DreamRules.grown", function()
	it("wakes a beast up one size bigger, the same in the rest and out of the bed", function()
		expect(DreamRules.grown(beast("Small", NOW))).toEqual(beast(nil))
		expect(DreamRules.grown(beast(nil, NOW))).toEqual(beast("Large"))
	end)

	it("says how big one that woke up was before", function()
		expect(DreamRules.before(beast("Large"))).toEqual(beast(nil))
		expect(DreamRules.before(beast(nil))).toEqual(beast("Small"))
	end)

	it("has nothing to give to a big one nor to a Legendary", function()
		expect(DreamRules.canGrow(beast("Small"))).toBe(true)
		expect(DreamRules.canGrow(beast(nil))).toBe(true)
		expect(DreamRules.canGrow(beast("Large"))).toBe(false)
		expect(DreamRules.canGrow(beast(nil, nil, "meadow_legendary"))).toBe(false)
	end)
end)

describe("DreamRules.left", function()
	it("counts down to the hour it wakes up, and stops at 0", function()
		expect(DreamRules.left(NOW + 90, NOW)).toBe(90)
		expect(DreamRules.left(NOW - 90, NOW)).toBe(0)
	end)
end)

describe("DreamRules.sleeper", function()
	it("finds the one in the bed", function()
		expect(DreamRules.sleeper({ beast(nil), beast("Small", NOW) })).toBe(2)
		expect(DreamRules.sleeper({ beast(nil) })).toBeNil()
	end)
end)
