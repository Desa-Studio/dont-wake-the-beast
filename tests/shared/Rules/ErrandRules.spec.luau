--!strict
-- Tests for ErrandRules (spec 009): the turns of the errands, which can be started, the giant each visit goes
-- to and the beasts that count.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Giant = require(ReplicatedStorage.Shared.Config.Giant)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ErrandRules = require(ReplicatedStorage.Shared.Rules.ErrandRules)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local ALL_BIOMES = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" }
-- How many errands are paid when the turn of `upgrade` comes.
local UPGRADE = 5

-- A player with three rebirths, who saves for the fourth, with `coins` and `levels` of upgrades.
local function facts(
	coins: number,
	levels: { [string]: number }?,
	biomes: { string }?,
	speed: number?
): Goal.Facts
	local upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
	for name, level in levels or {} do
		-- Reason: the levels are written by name.
		(upgrades :: any)[name] = level
	end
	return {
		beasts = 5,
		speed = speed or 0,
		rebirths = 3,
		upgrades = upgrades,
		biomes = biomes or { "Meadow", "Swamp", "Canyon" },
		collection = {},
		coins = coins,
		penSpace = 10,
		giant = false,
		drank = false,
		helped = false,
	}
end

describe("ErrandRules.at", function()
	it("never asks for beasts twice in a row, and always has one", function()
		for errands = 0, 40 do
			local errand, index = ErrandRules.at(errands)
			local after = ErrandRules.at(errands + 1)
			expect(Goals.Errands[index]).toBe(errand)
			expect({ errands, errand.Task == "bring" }).toEqual({ errands, after.Task ~= "bring" })
		end
	end)
end)

describe("ErrandRules.start", function()
	it("asks for an upgrade to who has one within reach that they hardly notice", function()
		expect(ErrandRules.at(UPGRADE).Id).toBe("upgrade")
		expect(ErrandRules.start(UPGRADE, facts(100))).toBe(UPGRADE)
	end)

	it("passes by it without the coins, or when all that is left eats into the savings", function()
		expect(ErrandRules.start(UPGRADE, facts(99))).toBe(UPGRADE + 1)
		-- The fourth rebirth asks for 1,500,000: up to 30,000 is little, and these cost more.
		local late = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 3, Suspension = 3 }
		expect(ErrandRules.start(UPGRADE, facts(1e6, late))).toBe(UPGRADE + 1)
		-- With Canyon to open, for 750,000, up to 15,000.
		local pen = { Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 3, Suspension = 3, Pen = 3 }
		expect(ErrandRules.start(UPGRADE, facts(1e6, pen, { "Meadow", "Swamp" }))).toBe(UPGRADE)
		local cage = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 2, Suspension = 3 }
		expect(ErrandRules.start(UPGRADE, facts(1e6, cage))).toBe(UPGRADE)
		expect(ErrandRules.start(UPGRADE, facts(1e6, cage, { "Meadow", "Swamp" }))).toBe(
			UPGRADE + 1
		)
	end)

	it("passes by it with every upgrade bought, and starts any other", function()
		local all = { Pen = 4, Feeder = 5, CalmKit = 3, SoftGrip = 5, Cage = 5, Suspension = 5 }
		expect(ErrandRules.start(UPGRADE, facts(1e9, all))).toBe(UPGRADE + 1)
		for errands = 0, 7 do
			if errands ~= UPGRADE then
				expect(ErrandRules.start(errands, facts(0))).toBe(errands)
			end
		end
	end)
end)

describe("ErrandRules.start of a visit", function()
	it("passes by a giant that is a long walk for who has just been reborn", function()
		-- The fifth visit of a player with everything open: the Salamander.
		local far = 8 * 2 + 3
		expect(ErrandRules.giantOf(far, ALL_BIOMES)).toBe("Salamander")
		expect(ErrandRules.start(far, facts(0, nil, ALL_BIOMES, 0))).toBe(far + 1)
		expect(ErrandRules.start(far, facts(0, nil, ALL_BIOMES, 1e6))).toBe(far)
		-- Everybody gets to the Bull.
		expect(ErrandRules.giantOf(3, ALL_BIOMES)).toBe("Bull")
		expect(ErrandRules.start(3, facts(0, nil, ALL_BIOMES, 0))).toBe(3)
	end)
end)

describe("ErrandRules.giantOf", function()
	it("goes to another giant each time, only where the player gets", function()
		local seen: { string } = {}
		for errands = 0, 8 * 3 - 1 do
			local name = ErrandRules.giantOf(errands, ALL_BIOMES)
			local isVisit = ErrandRules.at(errands).Task == "visit"
			expect({ errands, name ~= nil }).toEqual({ errands, isVisit })
			if name then
				table.insert(seen, name)
			end
		end
		expect(seen).toEqual({
			"Bull",
			"Crocodile",
			"Dragon",
			"PolarBear",
			"Salamander",
			"Bull",
		})
		expect(ErrandRules.giantOf(3, { "Meadow" })).toBe("Bull")
		expect(ErrandRules.giantOf(7, { "Meadow" })).toBe("Bull")
		expect(ErrandRules.giantOf(7, { "Meadow", "Swamp" })).toBe("Crocodile")
	end)

	it("is done by who passes by the middle of the way, and by nobody at home", function()
		for _, name in Goals.Visits do
			local head = Giant.Places[name].Spots[3]
			expect({ name, ErrandRules.isVisiting(name, Vector3.new(0, 3, head.Y)) }).toEqual({
				name,
				true,
			})
			expect(ErrandRules.isVisiting(name, Vector3.new(0, 3, 0))).toBe(false)
			expect(ErrandRules.isVisiting(name, Vector3.new(0 / 0, 3, 0))).toBe(false)
		end
	end)
end)

describe("ErrandRules.counts", function()
	it("takes the beasts an errand asks for and no others", function()
		local cases: { { errands: number, entry: Economy.PenEntry, counts: boolean } } = {
			{ errands = 0, entry = { species = "meadow_common" }, counts = true },
			{ errands = 0, entry = { species = "moon_common" }, counts = false },
			{ errands = 1, entry = { species = "meadow_common" }, counts = false },
			{ errands = 2, entry = { species = "meadow_uncommon" }, counts = false },
			{ errands = 2, entry = { species = "swamp_rare" }, counts = true },
			{ errands = 2, entry = { species = "meadow_legendary" }, counts = true },
			{ errands = 3, entry = { species = "meadow_epic" }, counts = false },
			{ errands = 4, entry = { species = "swamp_common" }, counts = true },
			{ errands = 4, entry = { species = "canyon_common" }, counts = false },
			{ errands = 6, entry = { species = "meadow_rare" }, counts = false },
			{ errands = 6, entry = { species = "meadow_epic" }, counts = true },
		}
		for _, case in cases do
			local counts = ErrandRules.counts(ErrandRules.at(case.errands), case.entry)
			expect({ case.errands, case.entry, counts }).toEqual({
				case.errands,
				case.entry,
				case.counts,
			})
		end
	end)
end)
