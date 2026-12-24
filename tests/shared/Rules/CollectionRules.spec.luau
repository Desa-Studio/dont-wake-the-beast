--!strict
-- Tests for CollectionRules: which form of a species a beast counts as, what a pen has already
-- shown, how far a biome is and when its reward can be collected (decision D95).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Obtained = Collection.Obtained

-- The four of Meadow, each in the form it is most often seen.
local function meadow(): Obtained
	return {
		meadow_common = { Normal = true },
		meadow_uncommon = { Normal = true },
		meadow_rare = { Golden = true },
		meadow_epic = { Normal = true, Shadow = true },
	}
end

-- Every species of the game that is not Legendary, and how many they are.
local function everySpecies(): (Obtained, number)
	local obtained: Obtained, count = {}, 0
	for _, biome in Biome.Names do
		for _, species in BeastRegistry.inBiome(biome) do
			if species.rarity ~= "Legendary" then
				obtained[species.id] = { Normal = true }
				count += 1
			end
		end
	end
	return obtained, count
end

describe("CollectionRules.formOf", function()
	it("is the mutation of the beast, or Normal without one", function()
		expect(CollectionRules.formOf({ species = "meadow_common" })).toBe("Normal")
		expect(CollectionRules.formOf({ species = "meadow_common", mutation = "Shadow" })).toBe(
			"Shadow"
		)
	end)

	it("does not count the size", function()
		expect(CollectionRules.formOf({ species = "meadow_common", size = "Large" })).toBe("Normal")
	end)
end)

describe("CollectionRules.fromBeasts", function()
	it("notes each species and form of a pen once", function()
		expect(CollectionRules.fromBeasts({
			{ species = "meadow_common" },
			{ species = "meadow_common", size = "Large" },
			{ species = "meadow_common", mutation = "Golden" },
			{ species = "swamp_rare", size = "Small" },
		})).toEqual({
			meadow_common = { Normal = true, Golden = true },
			swamp_rare = { Normal = true },
		})
	end)

	it("notes nothing for an empty pen", function()
		expect(CollectionRules.fromBeasts({})).toEqual({})
	end)
end)

describe("CollectionRules.note", function()
	it("adds a new species, and a new form of one that is there", function()
		local first, isNew = CollectionRules.note({}, { species = "meadow_common" })
		local second, isNewForm =
			CollectionRules.note(first, { species = "meadow_common", mutation = "Golden" })

		expect({ isNew, isNewForm }).toEqual({ true, true })
		expect(first).toEqual({ meadow_common = { Normal = true } })
		expect(second).toEqual({ meadow_common = { Normal = true, Golden = true } })
	end)

	it("says that a form already there is not new, whatever the size", function()
		local entry = { species = "meadow_common", size = "Large" :: "Large" }

		local obtained, isNew = CollectionRules.note(meadow(), entry)

		expect(isNew).toBe(false)
		expect(obtained).toEqual(meadow())
	end)

	it("does not touch the table it is given", function()
		local before = meadow()

		CollectionRules.note(before, { species = "meadow_common", mutation = "Crystal" })
		CollectionRules.note(before, { species = "swamp_common" })

		expect(before).toEqual(meadow())
	end)
end)

describe("CollectionRules.progress", function()
	it("counts a species once, whatever its mutation or size", function()
		local obtained = CollectionRules.fromBeasts({
			{ species = "meadow_common" },
			{ species = "meadow_common", mutation = "Golden" },
			{ species = "meadow_common", size = "Large" },
		})

		expect({ CollectionRules.progress(obtained, "Meadow") }).toEqual({ 1, 4 })
		expect({ CollectionRules.progress(obtained, "Swamp") }).toEqual({ 0, 4 })
	end)

	it("does not count a Legendary for the biome", function()
		local legendaries = 0
		for _, biome in Biome.Names do
			local obtained: Obtained = {}
			for _, species in BeastRegistry.inBiome(biome) do
				if species.rarity == "Legendary" then
					obtained[species.id] = { Normal = true }
					legendaries += 1
				end
			end
			expect({ CollectionRules.progress(obtained, biome) }).toEqual({ 0, 4 })
		end
		expect(legendaries).toBeGreaterThan(0)
	end)

	it("ignores a species the game does not have", function()
		local obtained = meadow()
		obtained.meadow_epic = nil :: any
		obtained.meadow_dragon = { Normal = true }

		expect({ CollectionRules.progress(obtained, "Meadow") }).toEqual({ 3, 4 })
	end)
end)

describe("CollectionRules.claimState", function()
	it("is open with a species missing, ready with the four and claimed for good", function()
		local three = meadow()
		three.meadow_rare = nil :: any

		local claimed = { Meadow = true }
		local state = CollectionRules.claimState
		expect(state({ obtained = three, claimed = {} }, "Meadow")).toBe("open")
		expect(state({ obtained = meadow(), claimed = {} }, "Meadow")).toBe("ready")
		expect(state({ obtained = meadow(), claimed = claimed }, "Meadow")).toBe("claimed")
		expect(state({ obtained = three, claimed = claimed }, "Meadow")).toBe("claimed")
		expect(state({ obtained = meadow(), claimed = claimed }, "Swamp")).toBe("open")
	end)

	it("is never ready for a biome without species", function()
		local view = { obtained = meadow(), claimed = {} }

		expect(CollectionRules.claimState(view, "Atlantis")).toBe("open")
	end)
end)

describe("CollectionRules.isComplete", function()
	it("is complete with every species that is not Legendary", function()
		local obtained, count = everySpecies()
		expect(count).toBe(20)
		expect(CollectionRules.isComplete(obtained)).toBe(true)

		obtained.volcano_epic = nil :: any
		expect(CollectionRules.isComplete(obtained)).toBe(false)
	end)
end)

describe("CollectionRules.dueCoins", function()
	it("pays a minute of what each form that waits makes", function()
		-- A Snorehorn makes 8 coins per second, and a Golden one twice as many.
		expect(CollectionRules.dueCoins({ meadow_rare = { Normal = true } }, "meadow_rare")).toBe(
			480
		)
		expect(
			CollectionRules.dueCoins(
				{ meadow_rare = { Normal = true, Golden = true } },
				"meadow_rare"
			)
		).toBe(1440)
	end)

	it("pays nothing for what does not wait or the game does not have", function()
		local due: Obtained =
			{ meadow_uncommon = { Pearl = true }, moon_common = { Normal = true } }
		for _, species in { "meadow_common", "meadow_uncommon", "moon_common" } do
			expect({ species, CollectionRules.dueCoins(due, species) }).toEqual({ species, 0 })
		end
	end)
end)
