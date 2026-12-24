--!strict
-- Tests for a herd of PenView after a sale: the beasts that stay keep their drawings, their slots and the
-- stroll they were on (decisions D99 and D128).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OWN, FRAME = PenHarness.Own, PenHarness.Frame
local mixed, without, gone = PenHarness.mixed, PenHarness.without, PenHarness.gone

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeCreature }
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("Herd after a sale", function()
	it("keeps the drawings of the beasts that stay", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		local before = PenHarness.places(harness)

		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)

		local kept = 0
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			kept += if before[drawing] then 1 else 0
		end
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(9)
		expect(kept).toBe(9)
	end)

	it("moves no beast more than a step", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		PenHarness.show(model, 1, without(beasts, 3))
		task.wait()

		local most = 0
		-- The pen is looked at again a few times per second: long enough for that and a while.
		for _ = 1, 60 do
			local before = PenHarness.places(harness)
			ClientHarness.advance(harness, FRAME)
			for _, drawing in PenHarness.drawingsOf(harness, 1) do
				most = math.max(most, gone(drawing, assert(before[drawing], "a new drawing")))
			end
		end
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(9)
		expect(most).toBeLessThan(0.05)
	end)

	it("sets off no more beasts than were walking", function()
		local beasts = mixed(30)
		local model = PenHarness.open(harness, OWN, beasts)
		PenHarness.toStroll(harness)
		local before = PenHarness.moving(harness)

		PenHarness.show(model, 1, without(beasts, 1))
		ClientHarness.check(harness)

		expect(math.abs(PenHarness.moving(harness) - before)).toBeLessThanOrEqual(2)
	end)
end)

describe("Herd in its places", function()
	it("keeps its size and goes on with its stroll", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		PenHarness.toStroll(harness)
		local before = PenHarness.places(harness)
		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)
		local scale = PenHarness.drawingsOf(harness, 1)[2]:GetScale()
		local walked = 0
		for _ = 1, PenHarness.Cycle do
			ClientHarness.advance(harness, 1)
			walked += PenHarness.moving(harness)
		end
		expect(walked).toBeGreaterThan(0)
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			expect(before[drawing]).toBeDefined()
		end
		expect(PenHarness.drawingsOf(harness, 1)[2]:GetScale()).toBe(scale)
	end)

	it("takes away the beast that was sold and no other like it", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		-- The third of the kinds is the only large one of the first three.
		local before = PenHarness.drawingsOf(harness, 1)
		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)
		local sold: { Model } = {}
		for _, drawing in before do
			if drawing.Parent == nil then
				table.insert(sold, drawing)
			end
		end
		expect(#sold).toBe(1)
		expect(sold[1]:GetScale()).toBeCloseTo(1.25, 5)
	end)
end)
