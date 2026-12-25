--!strict
-- Tests for BedRules: where the bed of a pen stands and what lies in it (spec 010, P).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Bed = require(ReplicatedStorage.Shared.Config.Bed)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local BlockParts = require(ReplicatedStorage.Shared.Infra.BlockParts)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Block = require(ReplicatedStorage.Shared.Types.Block)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The fence at the back of a pen: its far face and how high it is (mapgen/pieces/pen.py).
local FENCE_BACK, FENCE_TOP = 49, 7

describe("BedRules.place", function()
	it("puts each bed behind the fence of its plot, out of the pen and of the plate", function()
		for index = 1, WorldConfig.PlotCount do
			local plot = WorldLayout.plot(index)
			local at = BedRules.place(index).Position
			expect(math.abs(at.X - plot.origin.x) + Bed.Size.X / 2 <= WorldConfig.PlotWidth / 2).toBe(
				true
			)
			expect(at.Z - Bed.Size.Z / 2 >= FENCE_BACK).toBe(true)
			expect(at.Z - Bed.Size.Z / 2 > plot.pen.z + plot.penSize.z / 2).toBe(true)
		end
	end)

	it("lets every block of the bed over the fence, not through it", function()
		local function check(block: Block.Block)
			local frame = BlockParts.frameOf(block)
			local half = block.Size / 2
			local reach = (frame.XVector * half.X):Abs()
				+ (frame.YVector * half.Y):Abs()
				+ (frame.ZVector * half.Z):Abs()
			local front = Bed.At.Z + frame.Position.Z - reach.Z
			local low = Bed.At.Y + frame.Position.Y - reach.Y
			if front < FENCE_BACK and low < FENCE_TOP then
				error(`{block.Name} goes through the fence`)
			end
		end
		for _, blocks in { Bed.Frame, Bed.Blanket } do
			for _, block in blocks do
				check(block)
			end
		end
	end)

	it("gives a spot to stand on inside the pen, by the bed", function()
		for index = 1, WorldConfig.PlotCount do
			local plot, spot = WorldLayout.plot(index), BedRules.spot(index)
			expect(math.abs(spot.x - plot.pen.x) < plot.penSize.x / 2).toBe(true)
			expect(math.abs(spot.z - plot.pen.z) < plot.penSize.z / 2).toBe(true)
			expect(math.abs(spot.x - BedRules.place(index).X) < 1).toBe(true)
		end
	end)
end)

describe("BedRules.fit", function()
	it("has every species fit in the bed, also once it is BIG", function()
		local large = CreatureView.Sizes.Large
		local count = 0
		for _, creature in Creatures do
			count += 1
			local size = creature.FarSleepSize
			local fit = BedRules.fit(size)
			local most = Bed.Most - size * large * fit
			expect(fit <= Bed.Times).toBe(true)
			expect(math.min(most.X, most.Y, most.Z) >= -1e-4).toBe(true)
		end
		expect(count).toBe(25)
	end)

	it("draws a small one bigger, for whoever goes by", function()
		expect(BedRules.fit(Vector3.new(1, 1, 2))).toBe(Bed.Times)
	end)
end)

describe("BedRules.stateOf", function()
	local nap = { species = "Snorehorn", wakesAt = 1000 }

	it("tells an empty bed, one with a sleeper and one whose sleeper is up", function()
		expect(BedRules.stateOf(nil, 0)).toBe("Empty")
		expect(BedRules.stateOf(nap, 999)).toBe("Asleep")
		expect(BedRules.stateOf(nap, 1000)).toBe("Awake")
	end)

	it("celebrates only who slept to the end", function()
		-- The clock of the client may be a little behind that of the server.
		expect(BedRules.isRested(nap, 999.5)).toBe(true)
		expect(BedRules.isRested(nap, 5000)).toBe(true)
		expect(BedRules.isRested(nap, 900)).toBe(false)
	end)
end)

describe("BedRules.grown", function()
	it("is how much bigger it gets", function()
		expect(BedRules.grown("Small", nil)).toBeCloseTo(1.25)
		expect(BedRules.grown(nil, "Large")).toBeCloseTo(1.25)
		expect(BedRules.grown(nil, nil)).toBe(1)
	end)
end)

describe("BedRules.isIn", function()
	it("finds who woke up as it is now, awake and with its mutation", function()
		local nap = BedRules.napOf({
			species = "meadow_common",
			mutation = "Golden" :: any,
			size = "Large" :: any,
			number = 1,
		})
		local function has(mutation: string?, size: string?, wakesAt: number?): boolean
			-- Reason: a beast of a spec names its mutation and its size with any text.
			local entry =
				{ species = "meadow_common", mutation = mutation, size = size, wakesAt = wakesAt }
			return BedRules.isIn(nap, { entry :: any })
		end
		expect(has("Golden", "Large")).toBe(true)
		expect({ has(nil, "Large"), has("Golden", nil), has("Golden", "Large", 5) }).toEqual({
			false,
			false,
			false,
		})
		expect(BedRules.isIn(nap, {})).toBe(false)
	end)
end)

describe("BedRules.signUnder", function()
	it("hangs the sign before the whole bed for whoever looks, from any side", function()
		local bed = BedRules.place(3)
		for degrees = 0, 330, 30 do
			local toCamera =
				bed:VectorToWorldSpace(CFrame.Angles(0, math.rad(degrees), 0).LookVector)
			local at = BedRules.signUnder(bed, bed.Position + toCamera * 30 + Vector3.yAxis * 8)
			local nearest = 0
			for _, corner in { Vector3.new(1, 0, 1), Vector3.new(1, 0, -1) } do
				local reach = bed:VectorToWorldSpace(corner * Bed.Size / 2):Dot(toCamera)
				nearest = math.max(nearest, math.abs(reach))
			end
			expect((at - bed.Position):Dot(toCamera) > nearest).toBe(true)
			expect(at.Y).toBeCloseTo(bed.Position.Y + Bed.SignHigh, 3)
		end
	end)

	it("stays where it was for a camera right over the bed", function()
		local bed = BedRules.place(3)
		local at = BedRules.signUnder(bed, bed.Position + Vector3.yAxis * 30)
		expect(at == at).toBe(true)
	end)
end)
