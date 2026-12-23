--!strict
-- Tests for a herd of PenView after a sale: the beasts that stay keep their drawings and walk on from
-- where they are to the places of their new slots (decision D99).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local PenWalkRules = require(ReplicatedStorage.Shared.Rules.PenWalkRules)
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

-- How far from where it set off each beast that sets off within `seconds` stops, in studs.
local function strolls(seconds: number): { number }
	local found: { number } = {}
	local rested: PenHarness.Places = {}
	local setOff: PenHarness.Places = {}
	for _ = 1, seconds / FRAME do
		local before = PenHarness.places(harness)
		ClientHarness.advance(harness, FRAME)
		for drawing, at in before do
			local turned = drawing:GetPivot().LookVector:Angle(at.LookVector) > 1e-4
			local from = setOff[drawing]
			if turned or gone(drawing, at) > 1e-4 then
				setOff[drawing] = from or rested[drawing]
			else
				rested[drawing], setOff[drawing] = at, nil
				if from then
					table.insert(found, gone(drawing, from))
				end
			end
		end
	end
	return found
end

-- How far the drawing nearest to where the rules put the beast of `slot` now is, and that drawing.
local function nearestTo(slot: number): (number, Model)
	local now = harness.clock:now()
	local at = PenWalkRules.at(PenWalkRules.leg(1, slot, now), now)
	local best, nearest = math.huge, nil :: Model?
	for _, drawing in PenHarness.drawingsOf(harness, 1) do
		local studs = gone(drawing, CFrame.new(at.x, 0, at.z))
		if studs < best then
			best, nearest = studs, drawing
		end
	end
	return best, assert(nearest, "no drawings")
end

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
		local before = PenHarness.moving(harness)

		PenHarness.show(model, 1, without(beasts, 1))
		ClientHarness.check(harness)

		expect(math.abs(PenHarness.moving(harness) - before)).toBeLessThanOrEqual(2)
	end)
end)

describe("Herd in its new slots", function()
	it("sets off no beast just to come back, and takes each to its new place", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)

		local shortest, count = math.huge, 0
		for _, studs in strolls(PenWalk.LegSeconds + 1) do
			shortest, count = math.min(shortest, studs), count + 1
		end

		expect(count).toBeGreaterThan(0)
		expect(shortest).toBeGreaterThan(1.5)
		for slot = 1, 9 do
			expect((nearestTo(slot))).toBeLessThan(0.1)
		end
	end)

	it("takes away the beast that was sold and no other like it", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		local _, sold = nearestTo(3)
		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)
		expect(sold.Parent).toBeNil()
	end)
end)
