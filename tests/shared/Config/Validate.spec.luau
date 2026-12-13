--!strict
-- Tests for Validate: the checks that keep the server from starting with broken config.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Validate = require(ReplicatedStorage.Shared.Config.Validate)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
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

	it("refuses a species whose coins per second is not a whole number", function()
		local odd = species("odd", "Common", 1)
		odd.coinsPerSecond = 1.5

		expect(Validate.species(asList({ odd }))).toEqual({
			"species odd: coinsPerSecond must be a whole number",
		})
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

-- The game's mutations with `name` replaced by `entry` (nil drops it); a test breaks what it needs.
-- Reason: the copy breaks the type on purpose, as a broken Config would.
local function mutationsWith(name: string, entry: { [string]: any }?): any
	local copy: { [string]: any } = table.clone(Mutations) :: any
	copy[name] = entry
	return copy
end

describe("Validate.mutations and Validate.economy", function()
	it("passes the game's own Economy and Mutations", function()
		expect(Validate.mutations(Mutations)).toEqual({})
		expect(Validate.economy(Economy)).toEqual({})
	end)

	it("refuses mutation chances that add up to 1 or more", function()
		local greedy = mutationsWith("Golden", { Chance = 0.99, Coins = 2 })

		expect(Validate.mutations(greedy)).toEqual({
			"mutations: the chances add up to 1 or more",
		})
	end)

	it("names a missing mutation and one that does not multiply the coins", function()
		local problems = Validate.mutations(mutationsWith("Crystal", nil))
		local flat = Validate.mutations(mutationsWith("Shadow", { Chance = 0.002, Coins = 1 }))

		expect(problems).toEqual({ "mutation Crystal: is missing" })
		expect(flat).toEqual({ "mutation Shadow: Coins must be above 1" })
	end)

	it(
		"refuses an Economy number that is not positive, and a pen that starts above its max",
		function()
			-- Reason: the copy breaks the type on purpose, as a broken Config would.
			local broken: any = table.clone(Economy)
			broken.SellSeconds = 0
			broken.PenStart = 40

			expect(Validate.economy(broken)).toEqual({
				"economy: SellSeconds is missing or not a positive number",
				"economy: PenStart must not be above PenMax",
			})
		end
	)
end)

-- A copy of the game's Upgrades with `fields` laid over the entry of `name`.
-- Reason: the copy breaks the type on purpose, as a broken Config would.
local function upgradesWith(name: string, fields: { [string]: any }): any
	local copy: { [string]: any } = table.clone(Upgrades) :: any
	local entry: { [string]: any } = table.clone(copy[name])
	for field, value in fields do
		entry[field] = value
	end
	copy[name] = entry
	return copy
end

describe("Validate.upgrades", function()
	it("passes the game's own Upgrades", function()
		expect(Validate.upgrades(Upgrades, Economy)).toEqual({})
	end)

	it("refuses prices that do not grow with the level", function()
		local flat = upgradesWith("Feeder", { Prices = { 100, 300, 300, 2700, 8000 } })

		expect(Validate.upgrades(flat, Economy)).toEqual({
			"upgrade Feeder: the price of level 3 must be above that of level 2",
		})
	end)

	it("refuses a price list that is not one whole price per level", function()
		local short = upgradesWith("Cage", { Prices = { 800, 2400.5, 7200 } })

		expect(Validate.upgrades(short, Economy)).toEqual({
			"upgrade Cage: Prices has 3 entries, not one per level (5)",
			"upgrade Cage: the price of level 2 is not a positive whole number",
		})
	end)

	it("refuses a Pen that does not reach PenMax and a Calm Kit above CalmChargesMax", function()
		local pen = upgradesWith("Pen", { Step = 4 })
		local calmKit = upgradesWith("CalmKit", { Step = 2 })

		expect(Validate.upgrades(pen, Economy)).toEqual({
			"upgrades: PenStart + Pen.Step * Pen.MaxLevel must be PenMax (30), got 26",
		})
		expect(Validate.upgrades(calmKit, Economy)).toEqual({
			"upgrades: CalmCharges + CalmKit.Step * CalmKit.MaxLevel must not be above CalmChargesMax (5), got 8",
		})
	end)

	it("refuses a Soft Grip that would stop the bar at its last level", function()
		local softGrip = upgradesWith("SoftGrip", { Step = 0.2 })

		expect(Validate.upgrades(softGrip, Economy)).toEqual({
			"upgrades: SoftGrip.Step * SoftGrip.MaxLevel must be below 1, got 1",
		})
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
