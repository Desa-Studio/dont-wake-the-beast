--!strict
-- Tests for a herd of PenView after a sale: the beasts that stay keep their drawings, their slots and the
-- stroll they were on (decisions D99 and D128).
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

describe("Herd in its slots", function()
	it("goes on with its stroll as if nothing had been sold", function()
		local beasts = mixed(10)
		local model = PenHarness.open(harness, OWN, beasts)
		PenHarness.show(model, 1, without(beasts, 3))
		ClientHarness.check(harness)

		local worst, walked = 0, 0
		for _ = 1, PenWalk.LegSeconds + 1 do
			for _ = 1, 1 / FRAME do
				ClientHarness.advance(harness, FRAME)
			end
			walked += PenHarness.moving(harness)
			for slot = 1, 10 do
				worst = math.max(worst, if slot == 3 then 0 else (nearestTo(slot)))
			end
		end

		expect(walked).toBeGreaterThan(0)
		expect(worst).toBeLessThan(0.3)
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
