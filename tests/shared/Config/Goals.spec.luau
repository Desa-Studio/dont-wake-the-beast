--!strict
-- Tests for Config/Goals (spec 006): every goal can be done where it says, by a player who gets to it in
-- order, and what the check of the config says of a broken one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ValidateGoals = require(ReplicatedStorage.Shared.Config.ValidateGoals)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The goals up to the one with `id`, without it.
local function before(id: string): { [string]: number }
	local most: { [string]: number } = {}
	for _, goal in Goals.List do
		if goal.Id == id then
			return most
		end
		most[goal.Kind] = math.max(most[goal.Kind] or 0, goal.Need)
	end
	error(`no goal "{id}"`)
end

describe("Config/Goals", function()
	it("asks for thirteen things and passes its own check", function()
		expect(#Goals.List).toBe(13)
		expect(ValidateGoals.all(Goals)).toEqual({})
	end)

	it("asks for no more beasts than a pen without upgrades holds", function()
		for _, goal in Goals.List do
			if goal.Kind == "beasts" then
				expect(goal.Need).toBeLessThanOrEqual(Economy.PenStart)
			end
		end
	end)

	it("sends nobody for an Epic that is still too heavy for them", function()
		local speed = before("epic").speed
		local epic = BeastRegistry.get("meadow_epic")
		local home = WorldLayout.plot(4).delivery.center
		local meadow = WorldLayout.biome("Meadow")
		local far = home.z + meadow.start + 0.885 * meadow.length

		expect(MovementRules.indicator(speed, epic.weight, epic.sleepDrain, far)).never.toBe(
			"heavy"
		)
	end)
end)

describe("Config/Goals after a rebirth, which takes the Speed", function()
	it("sends nobody for a beast of Swamp that is still too heavy for them", function()
		local at = 0
		for index, goal in Goals.List do
			if goal.Id == "swampBeast" then
				at = index
			end
		end
		local training = Goals.List[at - 1]
		expect(training.Kind).toBe("speed")
		-- One rebirth done is not enough to be past it.
		expect(training.PassedAt).toBe(2)

		local band = Biomes.Swamp.Species[1]
		local common = BeastRegistry.get(band.species)
		local home, strip = WorldLayout.plot(4).delivery.center, WorldLayout.biome("Swamp")
		for _, along in { band.from, band.to } do
			local far = home.z + strip.start + along * strip.length
			local mark =
				MovementRules.indicator(training.Need, common.weight, common.sleepDrain, far)
			expect({ along, mark == "heavy" }).toEqual({ along, false })
		end
	end)
end)

describe("ValidateGoals.all", function()
	-- Reason: a broken config holds any type.
	local function problems(change: (goal: any) -> ()): { string }
		local list: { any } = {}
		for _, goal in Goals.List do
			table.insert(list, table.clone(goal :: any))
		end
		change(list[8])
		local config = table.clone(Goals) :: any
		config.List = list
		return ValidateGoals.all(config)
	end

	it("names what is wrong with a goal", function()
		expect(problems(function(goal)
			goal.Need = 0
		end)).toEqual({ "goal swamp: Need is not a positive whole number" })
		expect(problems(function(goal)
			goal.Biome = "Atlantis"
		end)).toEqual({ "goal swamp: Biome is not a biome of the game" })
		expect(problems(function(goal)
			goal.Kind = "dance"
		end)).toEqual({ "goal swamp: Kind is not one the game knows" })
		expect(problems(function(goal)
			goal.Id = "speed300"
		end)).toEqual({ "goal speed300 is there twice" })
	end)

	it("names what is wrong with the errands", function()
		local config = table.clone(Goals) :: any
		config.Errands = { Goals.List[1] }
		expect(ValidateGoals.all(config)).toEqual({
			"goal beasts4 is there twice",
			"goal beasts4: it comes round and its Kind is not errand",
			"goal beasts4: Task is not one the game knows",
			"goals: there are not two errands to take turns",
		})
	end)
end)

describe("ValidateGoals.all of what is done once", function()
	it("takes no goal named like a mark, nor a drink that gives back more than it costs", function()
		local config = table.clone(Goals) :: any
		config.Deeds = { Drank = "drank", Helped = "volcanoB" }
		config.DrinkShare = 1.5
		expect(ValidateGoals.all(config)).toEqual({
			"goal volcanoBeast starts like the mark of a deed",
			"goals: DrinkShare is over 1 or DrinkFrom under it",
		})
	end)
end)

describe("Config/Goals past the list", function()
	it("has every rebirth from the third and every biome", function()
		local rebirths, biomes = {}, { Canyon = true }
		for _, goal in Goals.Big do
			if goal.Kind == "rebirths" then
				table.insert(rebirths, goal.Need)
			elseif goal.Kind == "biome" and goal.Biome then
				biomes[goal.Biome] = true
			end
		end
		expect(rebirths).toEqual({ 3, 4, 5, 6, 7, 8, 9, 10 })
		expect(#Rebirth.Steps).toBe(10)
		for _, name in WorldLayout.biomes() do
			-- The first one is open to everybody, and Swamp is in the list.
			local isEarly = name == "Meadow" or name == "Swamp"
			expect({ name, isEarly or biomes[name] == true }).toEqual({ name, true })
		end
	end)

	it("says a new cart only of the rebirths that give one", function()
		for _, goal in Goals.Big do
			if goal.Kind == "rebirths" then
				local text = Copy.Goals.List[goal.Id]
				local hasCart = string.find(text, "cart", 1, true) ~= nil
				expect({ goal.Id, hasCart }).toEqual({ goal.Id, Rebirth.Steps[goal.Need].Cart })
			end
		end
	end)

	it("asks in an errand for nothing that waits for luck", function()
		for _, errand in Goals.Errands do
			local species = 0
			for _, band in Biomes.Meadow.Species do
				local rarity = BeastRegistry.get(band.species).rarity
				if errand.Rarity == nil or ErrandRules.isAtLeast(rarity, errand.Rarity) then
					species += band.count
				end
			end
			expect({ errand.Id, species > 0 }).toEqual({ errand.Id, true })
		end
	end)

	it("asks in an errand for beasts of the biomes that are open by then", function()
		for _, errand in Goals.Errands do
			local isOpen = errand.Biome == nil or errand.Biome == "Swamp"
			expect({ errand.Id, isOpen }).toEqual({ errand.Id, true })
		end
	end)
end)
