--!strict
-- Tests for ExpressionRules: the blocks of a face over an eye, as the looks of Config/Expressions say.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Expressions)
local ExpressionRules = require(ReplicatedStorage.Shared.Rules.ExpressionRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local LOOKS = Config.Looks
local HALF = Vector2.new(0.4, 0.3)

-- How low the edge of the upper lid of `look` comes at the end by the snout, and at the other one.
local function edgeOf(look: Config.Look): (number, number)
	local lid = ExpressionRules.blocks(look, HALF).Lid
	assert(lid, "it has no lid")
	local turn = math.rad(lid.Turn)
	local middle, reach = lid.At.Y - lid.Half.Y * math.cos(turn), lid.Half.X * math.sin(turn)
	return middle - reach, middle + reach
end

describe("ExpressionRules.blocks", function()
	it("shuts the eye asleep: the globe is its lid, with no pupil", function()
		local blocks = ExpressionRules.blocks(LOOKS.Asleep, HALF)
		expect(blocks.Pupil).toBeNil()
		expect(blocks.Lid).never.toBeNil()
		expect(blocks.Low).never.toBeNil()
	end)

	it("opens it whole awake, with no lids over it", function()
		local blocks = ExpressionRules.blocks(LOOKS.Awake, HALF)
		expect(blocks.Lid).toBeNil()
		expect(blocks.Low).toBeNil()
		expect(blocks.Pupil).never.toBeNil()
	end)

	it("covers a part of it, level, when it peeks", function()
		local snout, tail = edgeOf(LOOKS.Peek)
		expect(snout).toBeCloseTo(tail, 5)
		expect(snout).toBeLessThan(HALF.Y * 0.5)
		expect(snout).toBeGreaterThan(-HALF.Y * 0.5)
	end)

	it("comes down by the snout when it is furious, brow and lid, over a thinner pupil", function()
		local snout, tail = edgeOf(LOOKS.Furious)
		expect(snout).toBeLessThan(tail - HALF.Y * 0.5)
		local furious = ExpressionRules.blocks(LOOKS.Furious, HALF)
		local awake = ExpressionRules.blocks(LOOKS.Awake, HALF)
		local brow, calm =
			furious.Brow :: ExpressionRules.Block, awake.Brow :: ExpressionRules.Block
		expect(brow.Turn).toBeGreaterThan(calm.Turn + 20)
		expect(brow.At.Y).toBeLessThan(calm.At.Y)
		local slit = furious.Pupil :: ExpressionRules.Block
		expect(slit.Half.X).toBeLessThan((awake.Pupil :: ExpressionRules.Block).Half.X / 2)
	end)

	it("grows with the eye", function()
		local one = ExpressionRules.blocks(LOOKS.Peek, HALF)
		local two = ExpressionRules.blocks(LOOKS.Peek, HALF * 2)
		for name, block in one do
			local other = assert(two[name], "a block is missing")
			expect((other.Half - block.Half * 2).Magnitude).toBeCloseTo(0, 5)
			expect((other.At - block.At * 2).Magnitude).toBeCloseTo(0, 5)
		end
	end)
end)

describe("ExpressionRules.between", function()
	it("opens a shut eye from under its lid", function()
		local first = ExpressionRules.between(LOOKS.Asleep, LOOKS.Peek, 0)
		expect(first.Open).toBe(true)
		expect(first.Lid).toBe(1)
		local later = ExpressionRules.between(LOOKS.Asleep, LOOKS.Peek, 0.5)
		expect(later.Lid).toBeCloseTo((1 + LOOKS.Peek.Lid) / 2, 5)
		expect(ExpressionRules.between(LOOKS.Asleep, LOOKS.Peek, 1)).toEqual(LOOKS.Peek)
	end)

	it("shuts an open one the same way", function()
		local late = ExpressionRules.between(LOOKS.Peek, LOOKS.Asleep, 0.99)
		expect(late.Open).toBe(true)
		expect(late.Lid).toBeGreaterThan(0.95)
		expect(ExpressionRules.between(LOOKS.Peek, LOOKS.Asleep, 1).Open).toBe(false)
	end)
end)

describe("ExpressionRules.of", function()
	it("gives a face that goes with how the beast is", function()
		expect(ExpressionRules.of(true, nil)).toBe("Asleep")
		expect(ExpressionRules.of(true, "Peek")).toBe("Peek")
		expect(ExpressionRules.of(true, "Furious")).toBe("Asleep")
		expect(ExpressionRules.of(false, nil)).toBe("Awake")
		expect(ExpressionRules.of(false, "Peek")).toBe("Awake")
		expect(ExpressionRules.of(false, "Furious")).toBe("Furious")
	end)
end)
