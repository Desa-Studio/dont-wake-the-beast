--!strict
-- Tests for ProfileRules.validate on the fields of version 5 (decision D92): the Speed step, the
-- Second Chances, the tutorial and the receipts granted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local profileV5 = require(ReplicatedStorage.Tests.fixtures.ProfileV5)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local NAN = 0 / 0

-- The problems of the version 5 fixture with `value` in `field`.
local function problemsWith(field: string, value: unknown): { string }
	local saved = profileV5()
	saved[field] = value
	-- Reason: the point of the test is a profile whose fields may not match its type.
	return ProfileRules.validate(saved :: any)
end

-- Expects `value` in `field` to be the one problem of the profile, named by its field.
local function expectRefused(field: string, value: unknown)
	local problems = problemsWith(field, value)
	expect(#problems).toBe(1)
	expect(problems[1]).toContain(field)
end

describe("ProfileRules.validate on the shop fields", function()
	it("accepts the version 5 fixture and the last step of each ladder", function()
		expect(problemsWith("speedStep", 1)).toEqual({})
		expect(problemsWith("speedStep", 8)).toEqual({})
		expect(problemsWith("tutorialStep", 0)).toEqual({})
		expect(problemsWith("secondChances", 250)).toEqual({})
	end)

	it("refuses a speed step past the ladder", function()
		for _, step in { 9, -1, 1.5, NAN } do
			expectRefused("speedStep", step)
		end
	end)

	it("refuses a broken count of Second Chances", function()
		for _, count in { -1, 0.5, NAN, math.huge } do
			expectRefused("secondChances", count)
		end
	end)

	it("refuses a tutorial step past the sixth", function()
		for _, step in { 7, -1, 2.5, NAN } do
			expectRefused("tutorialStep", step)
		end
	end)
end)

describe("ProfileRules.validate on the receipts granted", function()
	it("refuses purchase ids that are not a list of texts", function()
		local withHole: { [number]: string } = { [1] = "a", [3] = "c" }
		expectRefused("purchaseIds", withHole)
		expectRefused("purchaseIds", { "a", 7 })
		expectRefused("purchaseIds", { "a", "" })
		expectRefused("purchaseIds", { receipt = "a" })
		expectRefused("purchaseIds", "a")
	end)

	it("accepts a list of 300 ids", function()
		local ids = {}
		for index = 1, 300 do
			table.insert(ids, `receipt-{index}`)
		end
		expect(problemsWith("purchaseIds", ids)).toEqual({})
		expect(problemsWith("purchaseIds", {})).toEqual({})
	end)

	it("keeps a saved profile with a broken field out, as it was saved", function()
		local broken: { [string]: any } =
			{ speedStep = 9, secondChances = -1, tutorialStep = 7, purchaseIds = { "a", 7 } }
		for field, value in broken do
			local saved, before = profileV5(), profileV5()
			saved[field] = value
			before[field] = value

			expect(function()
				ProfileRules.migrate(saved)
			end).toThrow(field)
			expect(saved).toEqual(before)
		end
	end)
end)
