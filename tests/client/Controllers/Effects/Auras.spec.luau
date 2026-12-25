--!strict
-- Tests for Auras: the light of the mutated beasts of the pens, a few in each (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CrownLooks = require(ReplicatedStorage.Shared.Config.CrownLooks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local AURA = "MutantAura"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The own pen with a beast of each of `mutations`, "" for none.
local function pen(mutations: { string }): Model
	local beasts: { PenHarness.Beast } = {}
	for _, mutation in mutations do
		table.insert(beasts, {
			species = "meadow_common",
			mutation = if mutation == "" then nil else mutation,
		})
	end
	local model = PenHarness.plotWith(harness, 1, PenHarness.coins(PenHarness.Own, 0), beasts)
	Steps.look(harness)
	-- The player looks at the pen from its gate.
	harness.here = PenHarness.drawingsOf(harness, 1)[1]:GetPivot().Position + Vector3.new(0, 5, 20)
	Steps.look(harness)
	return model
end

-- How far the nearest drawing of the pen is from `spot`.
local function nearest(spot: BasePart): number
	local best = math.huge
	for _, drawing in PenHarness.drawingsOf(harness, 1) do
		best = math.min(best, Steps.apart(drawing:GetPivot().Position, spot.Position))
	end
	return best
end

describe("Auras", function()
	it("stand on each mutated beast of a pen, and go with it", function()
		pen({ "Golden", "", "Shadow" })
		local lit = Steps.lit(harness, AURA)
		expect(#lit).toBe(2)

		for _ = 1, 20 do
			Steps.wait(harness, 0.5)
			for _, spot in lit do
				expect(nearest(spot) < 0.2).toBe(true)
			end
		end
	end)

	it("are of the rarest ones when there are too many", function()
		pen({ "Golden", "Golden", "Golden", "Golden", "Shadow", "Crystal" })
		local lit = Steps.lit(harness, AURA)
		expect(#lit).toBe(WonderLooks.MaxPenAuras)
		local seen = {}
		for _, spot in lit do
			seen[tostring(spot:GetAttribute("Mutation"))] = true
		end
		expect(seen).toEqual({ Golden = true, Crystal = true, Shadow = true })
	end)

	it("go out with the beast that leaves", function()
		local model = pen({ "Golden" })
		expect(#Steps.lit(harness, AURA)).toBe(1)
		PenHarness.show(model, 1, {})
		Steps.look(harness)
		Steps.look(harness)
		expect(Steps.lit(harness, AURA)).toEqual({})
	end)
end)

describe("Auras of beasts that stand still", function()
	it("take no write but that of one shape in three", function()
		pen({ "Golden", "Crystal", "Shadow" })
		local writes = 0
		for _, spot in Steps.crowns(harness) do
			spot:GetPropertyChangedSignal("CFrame"):Connect(function()
				writes += 1
			end)
		end
		for _ = 1, 9 do
			Steps.wait(harness, 1 / 60)
			task.wait()
		end
		expect(writes > 0).toBe(true)
		expect(writes <= 12).toBe(true)

		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		task.wait()
		writes = 0
		for _ = 1, 9 do
			Steps.wait(harness, 1 / 60)
			task.wait()
		end
		expect(writes).toBe(0)
	end)

	it("have their light again after Low", function()
		pen({ "Golden" })
		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		expect(Steps.lit(harness, AURA)).toEqual({})
		ctx.Effects.setDetail("High")
		Steps.wait(harness, 0.1)
		expect(#Steps.lit(harness, AURA)).toBe(1)
	end)
end)

describe("Auras of a pen far away", function()
	it("are none, however rare its beasts are", function()
		pen({ "Shadow", "Golden" })
		expect(#Steps.crowns(harness)).toBe(2)
		harness.here += Vector3.new(0, 0, CrownLooks.PenStuds * 2)
		Steps.look(harness)
		expect(Steps.crowns(harness)).toEqual({})
		expect(Steps.lit(harness, AURA)).toEqual({})
	end)
end)

describe("The shape at the feet of a mutated beast", function()
	it("stays in Low, without its light nor its specks", function()
		pen({ "Golden", "Crystal", "Shadow" })
		expect(#Steps.crowns(harness)).toBe(3)
		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		expect(Steps.lit(harness, AURA)).toEqual({})
		expect(#Steps.crowns(harness)).toBe(3)
	end)

	it("turns, but not for who wants no motion", function()
		pen({ "Golden" })
		local spot = Steps.crowns(harness)[1]
		local before = spot.CFrame.Rotation
		Steps.wait(harness, 1)
		expect(spot.CFrame.Rotation).never.toEqual(before)

		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		local still = spot.CFrame.Rotation
		Steps.wait(harness, 1)
		expect(spot.CFrame.Rotation).toEqual(still)
	end)

	it("is another one for each mutation", function()
		pen({ "Golden", "Crystal", "Shadow" })
		local kinds = {}
		for _, spot in Steps.crowns(harness) do
			local pieces: { [string]: number } = {}
			for _, item in spot:GetChildren() do
				pieces[item.ClassName] = (pieces[item.ClassName] or 0) + 1
			end
			table.insert(kinds, pieces)
			expect(nearest(spot) < 0.2).toBe(true)
		end
		expect(kinds[1]).never.toEqual(kinds[2])
		expect(kinds[2]).never.toEqual(kinds[3])
		expect(kinds[1]).never.toEqual(kinds[3])
	end)

	it("goes away with the beast", function()
		local model = pen({ "Golden" })
		expect(#Steps.crowns(harness)).toBe(1)
		PenHarness.show(model, 1, {})
		Steps.look(harness)
		Steps.look(harness)
		expect(Steps.crowns(harness)).toEqual({})
	end)
end)

describe("The shape at the feet of a beast that changes", function()
	it("changes its size with that of the beast, which a full pen draws smaller", function()
		pen({ "Shadow" })
		local spot = Steps.crowns(harness)[1]
		local function radius(): number
			return (spot:FindFirstChildWhichIsA("CylinderHandleAdornment") :: any).Radius
		end
		local before = radius()
		local drawing = PenHarness.drawingsOf(harness, 1)[1]
		drawing:ScaleTo(drawing:GetScale() * 0.8)
		Steps.look(harness)
		expect(radius() / before).toBeCloseTo(0.8, 2)
	end)

	it("lies on the ground, however low the feet of the beast reach", function()
		pen({ "Shadow" })
		local drawing = PenHarness.drawingsOf(harness, 1)[1]
		local foot = Instance.new("Part")
		foot.Size, foot.CFrame, foot.Anchored = Vector3.new(1, 6, 1), drawing:GetPivot(), true
		foot.Parent = drawing
		drawing:ScaleTo(drawing:GetScale() * 0.9)
		Steps.look(harness)
		expect(Steps.crowns(harness)[1].Position.Y).toBeCloseTo(0, 2)
	end)
end)
