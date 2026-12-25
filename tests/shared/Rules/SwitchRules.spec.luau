--!strict
-- Tests for SwitchRules: what the live config says becomes what the server goes by, and nothing written wrong
-- there does more than keep what there was (spec 011, AD).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Switches)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local SwitchRules = require(ReplicatedStorage.Shared.Rules.SwitchRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local FACTORY = SwitchRules.Factory
local KEYS = Config.Keys

describe("SwitchRules.read", function()
	it("has everything as it comes, with nothing published: all on but the Golden Hour", function()
		for _, raw in { {}, false, "x" } :: { unknown } do
			local values = SwitchRules.read(raw, FACTORY)
			expect(values).toEqual({ mother = true, sam = true, bed = true, goldenHour = false })
		end
		expect((SwitchRules.read(nil, FACTORY))).toEqual(FACTORY)
	end)

	it("turns off each one alone", function()
		local values, problems = SwitchRules.read({ [KEYS.Mother] = false }, FACTORY)
		expect(values).toEqual({ mother = false, sam = true, bed = true, goldenHour = false })
		expect(problems).toEqual({})
		expect((SwitchRules.read({ [KEYS.Sam] = false }, FACTORY)).sam).toBe(false)
		expect((SwitchRules.read({ [KEYS.Bed] = false }, FACTORY)).bed).toBe(false)
	end)

	it("has a Golden Hour only when the key says so, and none again when it goes", function()
		local on, problems = SwitchRules.read({ [KEYS.GoldenHour] = true }, FACTORY)
		expect({ on.goldenHour, #problems }).toEqual({ true, 0 })
		expect((SwitchRules.read({ [KEYS.GoldenHour] = "true" }, FACTORY)).goldenHour).toBe(true)
		expect((SwitchRules.read({ [KEYS.GoldenHour] = "yes" }, on)).goldenHour).toBe(true)
		expect((SwitchRules.read({}, on)).goldenHour).toBe(false)
		expect(SwitchRules.offOf(on)).toBeNil()
	end)

	it("takes a yes or no written as text", function()
		local written = { [KEYS.Mother] = "false", [KEYS.Sam] = "true" }
		local values, problems = SwitchRules.read(written, FACTORY)
		expect(values).toEqual({ mother = false, sam = true, bed = true, goldenHour = false })
		expect(problems).toEqual({})
	end)

	it("comes back on when the key goes", function()
		local off = SwitchRules.read({ [KEYS.Bed] = false }, FACTORY)
		expect((SwitchRules.read({}, off))).toEqual(FACTORY)
	end)
end)

describe("SwitchRules.read of a number", function()
	it("reads how often a mother comes in hundredths, from its least to its most", function()
		local limits = Config.MotherPercent
		for _, percent in { limits.Min, 15, limits.Max } do
			local values, problems = SwitchRules.read({ [KEYS.MotherPercent] = percent }, FACTORY)
			expect(values.motherChance).toBeCloseTo(percent / 100)
			expect(problems).toEqual({})
		end
		-- What the game comes with is within them.
		expect(Guards.Chance * 100 >= limits.Min and Guards.Chance * 100 <= limits.Max).toBe(true)
	end)

	it("keeps what there was for what is written wrong, and says which key", function()
		local before = SwitchRules.read({
			[KEYS.Mother] = false,
			[KEYS.MotherPercent] = 10,
		}, FACTORY)
		-- 0.4 is what who thinks in shares writes, and it would be next to none.
		local wrong: { unknown } =
			{ -1, Config.MotherPercent.Max + 1, 0.4, 0 / 0, math.huge, "10", {} }
		for _, percent in wrong do
			local values, problems = SwitchRules.read({
				[KEYS.Mother] = "off",
				[KEYS.MotherPercent] = percent,
			}, before)
			expect(values).toEqual(before)
			expect(#problems).toBe(2)
			expect(table.concat(problems)).toMatch(KEYS.MotherPercent)
		end
	end)
end)
