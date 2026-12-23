--!strict
-- Tests for ReachRules: what shows of the map from where the player is (spec 003, T034).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ReachRules = require(ReplicatedStorage.Shared.Rules.ReachRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local FLOWER, GIANT = 13, 150

local function inside(stage: string, deep: number): WorldLayout.Point
	return { x = 0, z = -(WorldLayout.biome(stage).start + deep) }
end

local function seen(from: WorldLayout.Point, at: WorldLayout.Point, size: number): boolean
	return ReachRules.isSeen(from, at, size, false, false)
end

describe("ReachRules", function()
	it("numbers the base and the stages in their order", function()
		expect(ReachRules.stageOf(0)).toBe(0)
		for index, biome in WorldLayout.biomes() do
			expect(ReachRules.stageOf(inside(biome, 1).z)).toBe(index)
		end
	end)

	it("shows a giant across its stage and from the ones beside it", function()
		local giant = inside("Swamp", 200)
		expect(seen(inside("Swamp", 5), giant, GIANT)).toBe(true)
		expect(seen(inside("Meadow", 5), giant, GIANT)).toBe(true)
		expect(seen(inside("Canyon", 390), giant, GIANT)).toBe(true)
	end)

	it("shows nothing of a stage that is farther than the next one", function()
		expect(seen({ x = 0, z = 0 }, inside("Swamp", 40), GIANT)).toBe(false)
		expect(seen(inside("Frost", 1), inside("Swamp", 399), GIANT)).toBe(false)
	end)

	it("shows the gate that closes a stage from the one before that stage", function()
		expect(seen({ x = 0, z = -40 }, inside("Swamp", 3), GIANT)).toBe(true)
	end)

	it("shows the small things from near only, and from nearer with low effects", function()
		local me = inside("Meadow", 10)
		expect(seen(me, inside("Meadow", 150), FLOWER)).toBe(true)
		expect(seen(me, inside("Meadow", 300), FLOWER)).toBe(false)
		expect(ReachRules.isSeen(me, inside("Meadow", 150), FLOWER, false, true)).toBe(false)
	end)

	it("keeps what shows a little farther than where it comes in", function()
		local me = inside("Meadow", 10)
		local edge = inside("Meadow", 192)
		expect(ReachRules.isSeen(me, edge, FLOWER, false, false)).toBe(false)
		expect(ReachRules.isSeen(me, edge, FLOWER, true, false)).toBe(true)
	end)
end)
