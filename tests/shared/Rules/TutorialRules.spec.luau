--!strict
-- Tests for TutorialRules: the facts that move the six steps, the steps a player skips and the goal
-- of each one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The fact of each step, in order.
local FACTS: { Tutorial.Fact } =
	{ "captured", "delivered", "collected", "trained", "rare", "upgraded" }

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
		local all = { speed = 150, upgrades = 1, rares = 1 }

		expect(TutorialRules.settle(3, all)).toBe(6)
		expect(TutorialRules.settle(3, { speed = 149, upgrades = 1, rares = 1 })).toBe(3)
		expect(TutorialRules.settle(3, { speed = 150, upgrades = 1, rares = 0 })).toBe(4)
		expect(TutorialRules.settle(4, { speed = 0, upgrades = 0, rares = 2 })).toBe(5)
		expect(TutorialRules.settle(6, all)).toBe(6)
	end)

	it("never skips the first three steps", function()
		for done = 0, 2 do
			local settled = TutorialRules.settle(done, { speed = 150, upgrades = 1, rares = 1 })
			expect(settled).toBe(done)
		end
	end)

	it("asks for 150 Speed", function()
		expect(TutorialRules.trainSpeed()).toBe(150)
	end)

	it("counts a Rare or better as the beast of the fifth step", function()
		expect(TutorialRules.isRare("meadow_common")).toBe(false)
		expect(TutorialRules.isRare("meadow_uncommon")).toBe(false)
		expect(TutorialRules.isRare("meadow_rare")).toBe(true)
		expect(TutorialRules.isRare("meadow_epic")).toBe(true)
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

		expect(free).toEqual({ "capture", "capture", "collect", "train", "rare", "upgrade" })
		expect(carrying).toEqual({ "capture", "deliver", "collect", "train", "bring", "upgrade" })
	end)

	it("sends a player who dropped the beast back to capture", function()
		expect(TutorialRules.goalOf(1, true)).toBe("deliver")
		expect(TutorialRules.goalOf(1, false)).toBe("capture")
	end)

	it("has no goal once done", function()
		expect(TutorialRules.goalOf(6, false)).toBeNil()
		expect(TutorialRules.goalOf(6, true)).toBeNil()
	end)
end)
