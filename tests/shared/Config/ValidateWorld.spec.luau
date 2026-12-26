--!strict
-- Tests for ValidateWorld: the checks of the biomes, the carts, the Legendary and the hazards
-- before the server starts (conflict C1 of plan-s5.md).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local ValidateWorld = require(ReplicatedStorage.Shared.Config.ValidateWorld)
local World = require(ReplicatedStorage.Shared.Config.World)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: the copies are plain tables that a test breaks on purpose, as a broken Config would.
type Loose = { [any]: any }

-- Returns a copy of `config` that shares no table with it, so a test can change it.
local function copy(config: Loose): Loose
	local out = {}
	for key, value in config do
		out[key] = if type(value) == "table" then copy(value) else value
	end
	return out
end

-- Reason: each frozen config is read as plain tables to copy it.
local function loose(config: any): Loose
	return copy(config)
end

-- A Swamp entry that passes every check, for the tests that need a second biome.
local function swamp(): Loose
	local entry = loose(Biomes.Meadow)
	entry.Species = {}
	return entry
end

-- Whether some problem in `problems` contains `text`.
local function mentions(problems: { string }, text: string): boolean
	for _, problem in problems do
		if string.find(problem, text, 1, true) then
			return true
		end
	end
	return false
end

describe("ValidateWorld.biomes", function()
	it("passes the game's own biomes, carts, Legendary and hazards", function()
		expect(ValidateWorld.biomes(World.BiomeOrder, Biomes, BiomePrices)).toEqual({})
		expect(ValidateWorld.carts(Carts, CartLooks, Rebirth)).toEqual({})
		expect(ValidateWorld.legendary(Legendary)).toEqual({})
		expect(ValidateWorld.hazards(Trip)).toEqual({})
		expect(ValidateWorld.all()).toEqual({})
	end)

	it("refuses a biome order that does not start with Meadow or repeats one", function()
		local late = ValidateWorld.biomes({ "Swamp", "Meadow" }, Biomes, BiomePrices)
		local twice = ValidateWorld.biomes({ "Meadow", "Swamp", "Swamp" }, Biomes, BiomePrices)

		expect(mentions(late, "Meadow")).toBe(true)
		expect(mentions(twice, "Swamp")).toBe(true)
	end)
end)

describe("ValidateWorld.biomes along the order", function()
	it("refuses a biome whose previous one is missing or comes later", function()
		local without = loose(Biomes)
		without.Swamp = nil

		-- Reason: the broken copy stands in for the config type on purpose.
		local cut = ValidateWorld.biomes(World.BiomeOrder, without :: any, BiomePrices)
		local unlisted = ValidateWorld.biomes({ "Meadow", "Canyon" }, Biomes, BiomePrices)
		local prices = { Canyon = 40000, Swamp = 750000 }
		local swapped = ValidateWorld.biomes({ "Meadow", "Canyon", "Swamp" }, Biomes, prices)

		for _, problems in { cut, unlisted, swapped } do
			expect(mentions(problems, "Canyon needs Swamp before it")).toBe(true)
		end
		without.Canyon, without.Frost, without.Volcano = nil, nil, nil
		-- Reason: as above. The last biomes are the ones the game may cut (decision D78).
		expect(ValidateWorld.biomes(World.BiomeOrder, without :: any, BiomePrices)).toEqual({})
	end)

	it("refuses prices that do not grow along the order", function()
		local biomes = loose(Biomes)
		biomes.Swamp = swamp()
		biomes.Canyon = swamp()
		biomes.Frost, biomes.Volcano = nil, nil
		local order = { "Meadow", "Swamp", "Canyon" }

		-- Reason: the broken copy stands in for the config type on purpose.
		local fine = ValidateWorld.biomes(order, biomes :: any, BiomePrices)
		local cheaper =
			ValidateWorld.biomes(order, biomes :: any, { Swamp = 40000, Canyon = 30000 })

		expect(fine).toEqual({})
		expect(mentions(cheaper, "Canyon")).toBe(true)
	end)
end)

describe("ValidateWorld.carts", function()
	it("refuses a cart row on a rebirth without a cart", function()
		local carts = loose(Carts)
		carts.Carts[1].Rebirth = 3

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateWorld.carts(carts :: any, CartLooks, Rebirth)

		expect(mentions(problems, "Rebirth")).toBe(true)
	end)

	it("refuses more cart rows than cart looks", function()
		local looks = loose(CartLooks)
		table.remove(looks.Looks)

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateWorld.carts(Carts, looks :: any, Rebirth)

		expect(mentions(problems, "Looks")).toBe(true)
	end)

	it("refuses slots or cage that do not grow", function()
		local slots = loose(Carts)
		slots.Carts[2].Slots = slots.Carts[1].Slots
		local cage = loose(Carts)
		cage.Carts[3].Cage = 90

		-- Reason: the broken copies stand in for the config type on purpose.
		local slotProblems = ValidateWorld.carts(slots :: any, CartLooks, Rebirth)
		local cageProblems = ValidateWorld.carts(cage :: any, CartLooks, Rebirth)

		expect(mentions(slotProblems, "Slots")).toBe(true)
		expect(mentions(cageProblems, "Cage")).toBe(true)
	end)
end)

describe("ValidateWorld.legendary", function()
	it("refuses a Legendary that is not of rarity Legendary or two in one biome", function()
		local epic = loose(Legendary)
		epic.Species = {
			{
				id = "meadow_king",
				name = "Meadow King",
				biome = "Meadow",
				rarity = "Epic",
				weight = 400,
				sleepDrain = 3.2,
				cageDamage = 25,
				coinsPerSecond = 250,
			},
		}
		local two = loose(Legendary)
		two.Species = { loose(epic.Species[1]), loose(epic.Species[1]) }
		for index, species in two.Species do
			species.rarity = "Legendary"
			species.id = `meadow_king_{index}`
		end

		-- Reason: the broken copies stand in for the config type on purpose.
		local rarity = ValidateWorld.legendary(epic :: any)
		local crowded = ValidateWorld.legendary(two :: any)

		expect(mentions(rarity, "meadow_king")).toBe(true)
		expect(mentions(crowded, "Meadow")).toBe(true)
	end)
end)

describe("ValidateWorld.night and hazards", function()
	it("refuses a night that does not fit in its turn or whose shares are not shares", function()
		expect(ValidateWorld.night(Night)).toEqual({})
		local broken: { [string]: unknown } = {
			EverySeconds = 30,
			FallSeconds = 25,
			TurnSeconds = 3,
			GoldenEvery = 1,
			MoonTurns = { 3, 2, 1, 1, 0 },
			LegendaryEvery = { 2 },
		}
		for field, value in broken do
			local night = loose(Night)
			night[field] = value
			-- Reason: the broken copy stands in for the config type on purpose.
			expect(mentions(ValidateWorld.night(night :: any), field)).toBe(true)
		end
	end)

	it("refuses a Golden Moon without a number of beasts for each biome", function()
		for _, turns in { { 3, 2, 1, 1 }, { 3, 2, 1, 1, 1, 1 } } do
			local night = loose(Night)
			night.MoonTurns = turns
			-- Reason: the broken copy stands in for the config type on purpose.
			expect(mentions(ValidateWorld.night(night :: any), "MoonTurns")).toBe(true)
		end
	end)

	it("refuses a mud slow outside (0, 1)", function()
		for _, slow in { 0, 1, 1.5 } do
			local trip = loose(Trip)
			trip.MudSlow = slow

			-- Reason: the broken copy stands in for the config type on purpose.
			local problems = ValidateWorld.hazards(trip :: any)

			expect(mentions(problems, "MudSlow")).toBe(true)
		end
	end)
end)
