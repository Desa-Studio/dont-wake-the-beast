--!strict
-- Tests for ProfileRules.validate and for how migrate completes and checks what it loads: a profile
-- that would break a rule is refused before any service sees it (decisions D64, D74 and D79). How a
-- profile reaches the current version is in ProfileRules.spec.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local profileV2 = require(ReplicatedStorage.Tests.fixtures.ProfileV2)
local profileV6 = require(ReplicatedStorage.Tests.fixtures.ProfileV6)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Returns the one problem of `problems` that names `subject`, and fails the test when not one does.
local function problemAbout(problems: { string }, subject: string): string
	local found = {}
	for _, problem in problems do
		if string.find(problem, subject, 1, true) then
			table.insert(found, problem)
		end
	end
	assert(#found == 1, `expected one problem about {subject}, got {#found}`)
	return found[1]
end

describe("ProfileRules.validate", function()
	it("passes the template", function()
		expect(ProfileRules.validate(ProfileRules.template())).toEqual({})
	end)

	it("accepts a version 6 profile", function()
		expect(ProfileRules.validate(profileV6())).toEqual({})
	end)

	it("refuses an upgrade level that is not a whole number in its range", function()
		local saved = profileV6()
		saved.upgrades.Feeder = 6
		saved.upgrades.Pen = 1.5
		saved.upgrades.CalmKit = -1

		local problems = ProfileRules.validate(saved)

		expect(#problems).toBe(3)
		expect(problemAbout(problems, "upgrades.Feeder")).toContain("0 to 5")
		expect(problemAbout(problems, "upgrades.Pen")).toContain("1.5")
		expect(problemAbout(problems, "upgrades.CalmKit")).toContain("0 to 3")
	end)

	it("refuses negative or infinite coins and uncollected", function()
		local saved = profileV6()
		saved.coins = -1
		saved.uncollected = math.huge

		local problems = ProfileRules.validate(saved)

		expect(#problems).toBe(2)
		problemAbout(problems, "coins")
		problemAbout(problems, "uncollected")
	end)

	it("refuses a settledAt that is not a number of 0 or more", function()
		for _, settledAt in { -5, 0 / 0 } do
			local saved = profileV6()
			saved.settledAt = settledAt

			local problems = ProfileRules.validate(saved)

			expect(#problems).toBe(1)
			problemAbout(problems, "settledAt")
		end
	end)
end)

describe("ProfileRules.validate with Speed, drink and whole coins", function()
	it("refuses a negative or infinite Speed", function()
		for _, speed in { -1, math.huge, 0 / 0 } do
			local saved = profileV6()
			saved.speed = speed

			local problems = ProfileRules.validate(saved)

			expect(#problems).toBe(1)
			problemAbout(problems, "speed")
		end
	end)

	it("refuses a drink end that is negative or not a number", function()
		for _, drinkUntil in { -1, 0 / 0, math.huge } do
			local saved = profileV6()
			saved.drinkUntil = drinkUntil

			local problems = ProfileRules.validate(saved)

			expect(#problems).toBe(1)
			problemAbout(problems, "drinkUntil")
		end
	end)

	it("refuses coins that are not a whole number", function()
		local saved = profileV6()
		saved.coins = 10.5

		local problems = ProfileRules.validate(saved)

		expect(#problems).toBe(1)
		expect(problemAbout(problems, "coins")).toContain("10.5")
	end)
end)

describe("ProfileRules.validate with rebirths", function()
	it("refuses rebirths that are not a whole number up to the last rebirth", function()
		for _, rebirths in { -1, 1.5, #Rebirth.Steps + 1, math.huge } do
			local saved = profileV6()
			saved.rebirths = rebirths

			local problems = ProfileRules.validate(saved)

			expect(#problems).toBe(1)
			expect(problemAbout(problems, "rebirths")).toContain(`0 to {#Rebirth.Steps}`)
		end
	end)

	it("passes no rebirth, one and the last one", function()
		for _, rebirths in { 0, 1, #Rebirth.Steps } do
			local saved = profileV6()
			saved.rebirths = rebirths

			expect(ProfileRules.validate(saved)).toEqual({})
		end
	end)
end)

describe("ProfileRules.validate with the pen", function()
	it("refuses a beast without a species", function()
		local saved = profileV6()
		saved.beasts[2] = { mutation = "Golden" }

		local problems = ProfileRules.validate(saved)

		expect(problems).toEqual({ "beasts[2] has no species" })
	end)

	it("refuses a beast of an unknown species or mutation", function()
		local saved = profileV6()
		saved.beasts[1] = { species = "meadow_dragon" }
		saved.beasts[2] = { species = "meadow_common", mutation = "Rainbow" }

		local problems = ProfileRules.validate(saved)

		expect(#problems).toBe(2)
		expect(problemAbout(problems, "beasts[1]")).toContain("meadow_dragon")
		expect(problemAbout(problems, "beasts[2]")).toContain("Rainbow")
	end)

	it("refuses a pen that is not a list", function()
		-- Reason: the cases mix the key types a broken save could hold.
		for _, beasts in { { [1] = {}, [3] = {} } :: any, { pet = {} } } do
			local saved = profileV6()
			for _, beast in beasts do
				beast.species = "meadow_common"
			end
			saved.beasts = beasts

			local problems = ProfileRules.validate(saved)

			expect(problems).toEqual({ "beasts is not a list" })
		end
	end)
end)

describe("ProfileRules.validate with biomes and the cart", function()
	it("accepts Canyon in a profile whatever the server has", function()
		-- The names come from Types/Biome, not from Config/Biomes: a server whose Canyon was cut
		-- loads the profile (focus 4 of plan-s5.md).
		local saved = profileV6()
		saved.biomes = { "Swamp", "Canyon" }

		expect(ProfileRules.validate(saved)).toEqual({})
	end)

	it(
		"refuses a biomes list with Meadow, a repeated name, an unknown name or Canyon without Swamp",
		function()
			-- Reason: the cases mix the types a broken save could hold.
			local cases: { any } = {
				{ biomes = { "Meadow" }, says = "Meadow" },
				{ biomes = { "Swamp", "Swamp" }, says = "twice" },
				{ biomes = { "Swamp", "Atlantis" }, says = "Atlantis" },
				{ biomes = { "Swamp", "Frost" }, says = "Frost without Canyon" },
				{ biomes = { "Swamp", 7 }, says = "7" },
				{ biomes = { "Canyon" }, says = "without Swamp" },
				{ biomes = { [1] = "Swamp", [3] = "Canyon" }, says = "not a list" },
				{ biomes = { first = "Swamp" }, says = "not a list" },
				{ biomes = "Swamp", says = "not a list" },
			}
			for _, case in cases do
				local saved = profileV6()
				saved.biomes = case.biomes

				local problems = ProfileRules.validate(saved)

				expect(#problems).toBe(1)
				expect(problemAbout(problems, "biomes")).toContain(case.says)
			end
		end
	)

	it("refuses a cartBroken that is not a boolean", function()
		for _, cartBroken in { "yes", 1 } :: { any } do
			local saved = profileV6()
			saved.cartBroken = cartBroken

			local problems = ProfileRules.validate(saved)

			expect(#problems).toBe(1)
			problemAbout(problems, "cartBroken")
		end
	end)
end)

describe("ProfileRules.migrate with nested data", function()
	it("fills a missing upgrade level instead of refusing the profile", function()
		local saved = profileV2()
		saved.upgrades.Cage = nil

		local profile = ProfileRules.migrate(saved)

		expect(profile.upgrades).toEqual({
			Pen = 1,
			Feeder = 2,
			CalmKit = 0,
			SoftGrip = 0,
			Cage = 0,
			Suspension = 0,
		})
	end)

	it("leaves an invalid profile as it came", function()
		local saved = profileV2()
		saved.upgrades.Cage = nil
		saved.beasts[1] = { species = "meadow_dragon" }
		local untouched = profileV2()
		untouched.upgrades.Cage = nil
		untouched.beasts[1] = { species = "meadow_dragon" }

		expect(function()
			ProfileRules.migrate(saved)
		end).toThrow("the profile is invalid")
		-- Not even the missing level was filled: the next server reads exactly what was saved.
		expect(saved).toEqual(untouched)
	end)
end)
