--!strict
-- Tests for BadgeRules: which badges what a player did earns (spec 007, I1-T1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Badges = require(ReplicatedStorage.Shared.Config.Badges)
local BadgeRules = require(ReplicatedStorage.Shared.Rules.BadgeRules)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local Badge = require(ReplicatedStorage.Shared.Types.Badge)
local Biome = require(ReplicatedStorage.Shared.Types.Biome)
local Collection = require(ReplicatedStorage.Shared.Types.Collection)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- What a player did, and what it earns.
local CASES: { { any } } = {
	{ { collection = { meadow_rare = { Normal = true } } }, { "FirstBeast" } },
	{
		{ collection = { meadow_rare = { Crystal = true } } },
		{ "FirstBeast", "FirstCrystal" },
	},
	{
		{ collection = { meadow_rare = { Shadow = true } } },
		{ "FirstBeast", "FirstShadow" },
	},
	{ { collection = { meadow_rare = { Golden = true } } }, { "FirstBeast" } },
	{
		{ collection = { meadow_legendary = { Normal = true } } },
		{ "FirstBeast", "FirstLegendary" },
	},
	{ { rebirths = 1 }, { "FirstRebirth" } },
	{ { rebirths = 10 }, { "FirstRebirth" } },
	{ { biomes = { "Meadow", "Swamp" } }, { "OpenSwamp" } },
	{
		{ biomes = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" } },
		{ "OpenSwamp", "OpenCanyon", "OpenFrost", "OpenVolcano" },
	},
	{ { isPenFull = true }, { "FullPen" } },
}

-- A new player with `changes`.
local function facts(changes: { [string]: any }): Badge.Facts
	local all: { [string]: any } =
		{ collection = {}, rebirths = 0, biomes = { "Meadow" }, isPenFull = false }
	for key, value in changes do
		all[key] = value
	end
	-- Reason: the fields of the record are filled by name.
	return all :: any
end

describe("BadgeRules.earned", function()
	it("gives nothing to who did nothing", function()
		expect(BadgeRules.earned(facts({}))).toEqual({})
	end)

	it("gives each badge for its own feat", function()
		for _, case in CASES do
			expect({ case[1], BadgeRules.earned(facts(case[1])) }).toEqual({ case[1], case[2] })
		end
	end)

	it("asks for every beast but the Legendary ones for the last badge", function()
		local collection: Collection.Obtained = {}
		for _, biome in Biome.Names do
			for _, species in BeastRegistry.inBiome(biome) do
				if species.rarity ~= "Legendary" then
					collection[species.id] = { Normal = true }
				end
			end
		end
		expect(BadgeRules.earned(facts({ collection = collection }))).toEqual({
			"FirstBeast",
			"AllBeasts",
		})
		collection.volcano_epic = nil
		expect(BadgeRules.earned(facts({ collection = collection }))).toEqual({ "FirstBeast" })
	end)

	it("ignores a species this server does not have", function()
		local collection = { moon_common = { Normal = true } }
		expect(BadgeRules.earned(facts({ collection = collection }))).toEqual({ "FirstBeast" })
	end)
end)

describe("Config/Badges", function()
	it("has one id for each badge of the game, and no other", function()
		local names: { [string]: boolean } = {}
		for _, name in Badge.Names do
			names[name] = true
			local id = Badges.Ids[name]
			expect({ name, type(id) == "number" and id >= 0 and id % 1 == 0 }).toEqual({
				name,
				true,
			})
		end
		for name in Badges.Ids do
			expect({ name, names[name] }).toEqual({ name, true })
		end
	end)
end)
