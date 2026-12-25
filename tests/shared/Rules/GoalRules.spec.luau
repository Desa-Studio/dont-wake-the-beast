--!strict
-- Tests for GoalRules: which goal comes next, how far the player is in it, what counts as done and what it
-- pays (specs 006 and 009).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A player who has nothing, with `fields` over it.
local function facts(fields: { [string]: unknown }?): Goal.Facts
	-- Reason: the fields a case changes are merged by name.
	local made: any = {
		beasts = 0,
		speed = 0,
		rebirths = 0,
		upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		biomes = { "Meadow" },
		collection = {},
		coins = 0,
		penSpace = 10,
		giant = false,
		drank = false,
		helped = false,
		legendary = nil,
	}
	for field, value in fields or {} do
		made[field] = value
	end
	return made
end

local function goal(id: string): Goal.Goal
	for _, goals in { Goals.List, Goals.Big, Goals.Errands } do
		for _, one in goals do
			if one.Id == id then
				return one
			end
		end
	end
	error(`no goal "{id}"`)
end

describe("GoalRules.at", function()
	it("gives the goals in order and none after the last", function()
		expect(GoalRules.at(0)).toBe(Goals.List[1])
		expect(GoalRules.at(#Goals.List - 1)).toBe(Goals.List[#Goals.List])
		expect(GoalRules.at(#Goals.List)).toBeNil()
	end)

	it("gives none to who did more goals than this version has", function()
		expect(GoalRules.at(#Goals.List + 5)).toBeNil()
	end)
end)

describe("GoalRules.have", function()
	it("counts what the player has of each kind", function()
		local levels = { Pen = 1, Feeder = 1, CalmKit = 0, SoftGrip = 0, Cage = 2, Suspension = 1 }
		expect(GoalRules.have(goal("beasts4"), facts({ beasts = 3 }))).toBe(3)
		expect(GoalRules.have(goal("speed300"), facts({ speed = 150.7 }))).toBe(150)
		expect(GoalRules.have(goal("upgrades3"), facts({ upgrades = levels }))).toBe(3)
		expect(GoalRules.have(goal("cart"), facts({ upgrades = levels }))).toBe(1)
		expect(GoalRules.have(goal("rebirth2"), facts({ rebirths = 1 }))).toBe(1)
		expect(GoalRules.have(goal("swamp"), facts({ biomes = { "Meadow", "Swamp" } }))).toBe(1)
		expect(GoalRules.have(goal("swamp"), facts())).toBe(0)
	end)

	it("never counts more than the goal asks", function()
		expect(GoalRules.have(goal("beasts4"), facts({ beasts = 30 }))).toBe(4)
		expect(GoalRules.have(goal("speed300"), facts({ speed = 5000 }))).toBe(300)
	end)

	it("takes an Epic or better, in any form, and no lesser beast", function()
		local epic = goal("epic")
		local rare = { meadow_common = { Normal = true }, meadow_rare = { Golden = true } }
		expect(GoalRules.have(epic, facts({ collection = rare }))).toBe(0)
		expect(GoalRules.have(epic, facts({ collection = { meadow_epic = { Golden = true } } }))).toBe(
			1
		)
		expect(
			GoalRules.have(epic, facts({ collection = { meadow_legendary = { Normal = true } } }))
		).toBe(1)
	end)

	it("takes a beast of the biome it names, and skips a species this server lacks", function()
		local ofSwamp = goal("swampBeast")
		local unknown = { atlantis_epic = { Normal = true }, meadow_epic = { Normal = true } }
		expect(GoalRules.have(ofSwamp, facts({ collection = unknown }))).toBe(0)
		expect(
			GoalRules.have(ofSwamp, facts({ collection = { swamp_common = { Normal = true } } }))
		).toBe(1)
	end)
end)

describe("GoalRules.isMet", function()
	it("is met with all it asks and not with less", function()
		expect(GoalRules.isMet(goal("speed300"), facts({ speed = 299.9 }))).toBe(false)
		expect(GoalRules.isMet(goal("speed300"), facts({ speed = 300 }))).toBe(true)
	end)

	it("stays met after the rebirth that took what it asks", function()
		for _, id in { "beasts4", "speed300", "upgrades3", "speed1000", "epic", "beasts8" } do
			expect(GoalRules.isMet(goal(id), facts())).toBe(false)
			expect(GoalRules.isMet(goal(id), facts({ rebirths = 1 }))).toBe(true)
		end
		expect(GoalRules.isMet(goal("cart"), facts({ rebirths = 2 }))).toBe(false)
		expect(GoalRules.isMet(goal("cart"), facts({ rebirths = 3 }))).toBe(true)
	end)
end)

describe("GoalRules.reward", function()
	it("pays thirty seconds of the pen in whole coins, and fifty at least", function()
		expect(GoalRules.reward(0)).toBe(50)
		expect(GoalRules.reward(1)).toBe(50)
		expect(GoalRules.reward(10.05)).toBe(301)
	end)
end)
