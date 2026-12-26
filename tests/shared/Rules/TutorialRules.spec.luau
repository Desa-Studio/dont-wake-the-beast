--!strict
-- Tests for TutorialRules: the facts that move the seven steps, the steps a player skips and the goal
-- of each one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The fact of each step, in order.
local FACTS: { Tutorial.Fact } =
	{ "captured", "delivered", "collected", "uncommon", "trained", "rare", "upgraded" }

describe("TutorialRules steps", function()
	it("moves only with the fact of its step", function()
		expect(TutorialRules.STEPS).toBe(#FACTS)
		for done = 0, TutorialRules.STEPS do
			for index, fact in FACTS do
				local expected = if index == done + 1 then done + 1 else done
				expect({ done, fact, TutorialRules.next(done, fact) }).toEqual({
					done,
					fact,
					expected,
				})
			end
		end
	end)

	it("skips what the player already did", function()
		local all = { speed = 150, upgrades = 1, uncommons = 1, rares = 1 }
		local function settle(done: number, changed: { [string]: number }): number
			local facts = table.clone(all)
			for field, value in changed do
				facts[field] = value
			end
			return TutorialRules.settle(done, facts)
		end

		expect(settle(3, {})).toBe(7)
		expect(settle(3, { uncommons = 0, rares = 0 })).toBe(3)
		expect(settle(3, { speed = 149 })).toBe(4)
		expect(settle(4, { rares = 0 })).toBe(5)
		expect(settle(5, { speed = 0, upgrades = 0 })).toBe(6)
		expect(settle(7, {})).toBe(7)
	end)

	it("never skips the first three steps", function()
		for done = 0, 2 do
			local settled =
				TutorialRules.settle(done, { speed = 150, upgrades = 1, uncommons = 1, rares = 1 })
			expect(settled).toBe(done)
		end
	end)
end)

describe("TutorialRules facts", function()
	it("asks for 150 Speed", function()
		expect(TutorialRules.trainSpeed()).toBe(150)
	end)

	it("counts an Uncommon or better as the beast of the fourth step", function()
		expect(TutorialRules.isUncommon("meadow_common")).toBe(false)
		expect(TutorialRules.isUncommon("meadow_uncommon")).toBe(true)
		expect(TutorialRules.isUncommon("meadow_epic")).toBe(true)
	end)

	it("counts a Rare or better as the beast of the sixth step", function()
		expect(TutorialRules.isRare("meadow_common")).toBe(false)
		expect(TutorialRules.isRare("meadow_uncommon")).toBe(false)
		expect(TutorialRules.isRare("meadow_rare")).toBe(true)
		expect(TutorialRules.isRare("meadow_epic")).toBe(true)
	end)
end)

-- A beast of `species` in `state` at `x`, on the line of the home of the test.
local function beastAt(id: string, species: string, state: Beast.State, x: number): Beast.Record
	return { id = id, species = species, state = state, position = Vector3.new(x, 1, 0) }
end

describe("TutorialRules.nearest", function()
	local HOME = { x = 0, z = 0 }

	it("finds the sleeping beast of the species with the shortest way home", function()
		local beasts = {
			beastAt("far", "meadow_rare", "Sleeping", -300),
			beastAt("near", "meadow_rare", "Sleeping", 200),
			beastAt("carried", "meadow_rare", "Carried", 100),
			beastAt("other", "meadow_common", "Sleeping", 50),
		}

		local found = TutorialRules.nearest(beasts, "meadow_rare", HOME)
		expect(found and found.id).toBe("near")
	end)

	it("finds none while no beast of the species sleeps", function()
		local beasts = { beastAt("loose", "meadow_rare", "Loose", 10) }

		expect(TutorialRules.nearest(beasts, "meadow_rare", HOME)).toBeNil()
	end)
end)

describe("TutorialRules.isShown", function()
	it("tells a view that changed its step, its goal or its place", function()
		local view: Tutorial.TutorialView = { step = 5, goal = "rare", at = { x = 1, z = 2 } }

		expect(TutorialRules.isShown(view, { step = 5, goal = "rare", at = { x = 1, z = 2 } })).toBe(
			true
		)
		expect(TutorialRules.isShown(nil, view)).toBe(false)
		expect(TutorialRules.isShown(view, { step = 4, goal = "rare", at = view.at })).toBe(false)
		expect(TutorialRules.isShown(view, { step = 5, goal = "bring", at = view.at })).toBe(false)
		expect(TutorialRules.isShown(view, { step = 5, goal = "rare", at = { x = 1, z = 3 } })).toBe(
			false
		)
		expect(TutorialRules.isShown(view, { step = 5, goal = "rare" })).toBe(false)
	end)
end)

describe("TutorialRules goals", function()
	it("shows a goal for each step, with and without a beast in the arms", function()
		local free: { Tutorial.Goal? } = {}
		local carrying: { Tutorial.Goal? } = {}
		for done = 0, TutorialRules.STEPS - 1 do
			table.insert(free, TutorialRules.goalOf(done, false))
			table.insert(carrying, TutorialRules.goalOf(done, true))
		end

		expect(free).toEqual({
			"capture",
			"capture",
			"collect",
			"uncommon",
			"train",
			"rare",
			"upgrade",
		})
		expect(carrying).toEqual({
			"capture",
			"deliver",
			"collect",
			"deliver",
			"deliver",
			"bring",
			"upgrade",
		})
	end)

	it("sends a player who dropped the beast back to capture", function()
		expect(TutorialRules.goalOf(1, true)).toBe("deliver")
		expect(TutorialRules.goalOf(1, false)).toBe("capture")
	end)

	it("sends a beast in the arms home before training", function()
		expect(TutorialRules.goalOf(4, true)).toBe("deliver")
		expect(TutorialRules.goalOf(4, false)).toBe("train")
	end)

	it("has no goal once done", function()
		expect(TutorialRules.goalOf(7, false)).toBeNil()
		expect(TutorialRules.goalOf(7, true)).toBeNil()
	end)
end)

describe("TutorialRules.protectedSpecies", function()
	it("protects the beast of each trip on its way home", function()
		local species: { string } = {}
		for done = 0, TutorialRules.STEPS do
			table.insert(species, TutorialRules.protectedSpecies(done) or "none")
		end

		expect(species).toEqual({
			"meadow_common",
			"meadow_common",
			"none",
			"meadow_uncommon",
			"none",
			"meadow_rare",
			"none",
			"none",
		})
	end)
end)

describe("TutorialRules.endsUnheard", function()
	it("is so for the training alone", function()
		local unheard = {}
		for step = 1, TutorialRules.STEPS + 1 do
			if TutorialRules.endsUnheard(step) then
				table.insert(unheard, step)
			end
		end
		expect(unheard).toEqual({ 5 })
	end)
end)
