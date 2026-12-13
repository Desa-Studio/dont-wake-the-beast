--!strict
-- Tests for Validate: the checks that keep the server from starting with broken config.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Validate = require(ReplicatedStorage.Shared.Config.Validate)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A well-formed species of Meadow whose numbers all equal `size`; a test breaks what it needs.
local function species(id: string, rarity: Beast.Rarity, size: number): { [string]: any }
	return {
		id = id,
		name = `Beast {id}`,
		biome = "Meadow",
		rarity = rarity,
		weight = size,
		sleepDrain = size,
		cageDamage = size,
		coinsPerSecond = size,
	}
end

-- Reason: the tests hand Validate species that break the type on purpose, as a broken Config would.
local function asList(list: { { [string]: any } }): { Beast.Species }
	return list :: any
end

describe("Validate.species, each entry", function()
	it("names the field when a species misses its weight", function()
		local broken = species("x", "Common", 1)
		broken.weight = nil

		expect(Validate.species(asList({ broken }))).toEqual({
			"species x: weight is missing or not a positive number",
		})
	end)

	it("refuses a species of a biome the world does not have", function()
		local lost = species("lost", "Common", 1)
		lost.biome = "Lava"

		local problems = Validate.species(asList({ lost }))

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("lost")
		expect(problems[1]).toMatch("Lava")
	end)

	it("names an entry that is not a species", function()
		local list: { any } = { 5, species("ok", "Common", 1), true }

		expect(Validate.species(list :: any)).toEqual({
			"species #1: is not a table",
			"species #3: is not a table",
		})
	end)
end)

describe("Validate.species, between entries", function()
	it("refuses a rarer species that is not heavier than the one before", function()
		local common = species("small", "Common", 5)
		local uncommon = species("big", "Uncommon", 10)
		uncommon.weight = 5

		local problems = Validate.species(asList({ common, uncommon }))

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("weight")
		expect(problems[1]).toMatch("small")
		expect(problems[1]).toMatch("big")
	end)

	it("refuses two species with the same id", function()
		local problems = Validate.species(asList({
			species("twin", "Common", 1),
			species("twin", "Common", 1),
		}))

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("twin")
	end)
end)

describe("Validate.all and Validate.assert", function()
	it("passes the game's own config", function()
		expect(Validate.all()).toEqual({})
		expect(function()
			Validate.assert()
		end).never.toThrow()
	end)

	it("assert throws with every problem in the message", function()
		local noWeight = species("x", "Common", 1)
		noWeight.weight = nil
		local lost = species("lost", "Common", 1)
		lost.biome = "Lava"
		local problems = Validate.species(asList({ noWeight, lost }))

		expect(#problems).toBe(2)
		expect(function()
			Validate.assert(problems)
		end).toThrow(`Config is invalid:\n{problems[1]}\n{problems[2]}`)
	end)
end)
