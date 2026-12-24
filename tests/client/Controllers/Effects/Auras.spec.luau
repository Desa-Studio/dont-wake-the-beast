--!strict
-- Tests for Auras: the light of the mutated beasts of the pens, a few in each (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

	it("do not show in Low", function()
		pen({ "Golden", "Crystal" })
		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		expect(Steps.lit(harness, AURA)).toEqual({})
	end)
end)
