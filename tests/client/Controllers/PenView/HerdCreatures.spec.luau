--!strict
-- Tests for the creatures of a herd: PenView moves the root of each one alone, and all that shows of
-- it goes with it, animated or not.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeCreature }
end)

-- Boots the client with a full pen of creatures, the player's own, and the camera close to it.
local function start()
	ClientHarness.boot(harness)
	local coins = PenHarness.coins(PenHarness.Own, 0)
	PenHarness.plotWith(harness, 1, coins, PenHarness.alike("meadow_common", 30))
	PenHarness.cameraNear(harness, 1, 20)
	ClientHarness.check(harness)
end

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How far from its pivot is the part of a creature that shows farthest from it.
local function loosest(): number
	local most = 0
	for _, drawing in PenHarness.drawingsOf(harness, 1) do
		local at = drawing:GetPivot().Position
		for _, part in drawing:GetChildren() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				most = math.max(most, (part.Position - at).Magnitude)
			end
		end
	end
	return most
end

-- Every part of FakeCreature is within this of its pivot, in any clip.
local WHOLE = 2.5

-- The farthest a part gets from its beast over a whole stroll and rest.
local function strays(): number
	local most = 0
	for _ = 1, PenHarness.Cycle * 4 do
		for _ = 1, 4 do
			ClientHarness.advance(harness, 1 / 16)
		end
		most = math.max(most, loosest())
	end
	return most
end

describe("Herd creatures", function()
	it("are whole in their place from the frame they appear in", function()
		start()
		expect(loosest()).toBeLessThan(WHOLE)
		-- Also those that come back from the reserve.
		local model = assert(harness.serverRoot:FindFirstChild("Plot1"), "no plot") :: Model
		PenHarness.show(model, 1, {})
		ClientHarness.check(harness)
		PenHarness.show(model, 1, PenHarness.alike("meadow_common", 30))
		ClientHarness.check(harness)
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(30)
		expect(loosest()).toBeLessThan(WHOLE)
	end)

	it("walk in one piece near and far", function()
		start()
		expect(strays()).toBeLessThan(WHOLE)
		PenHarness.cameraNear(harness, 1, 100)
		expect(strays()).toBeLessThan(WHOLE)
		PenHarness.cameraNear(harness, 1, 20)
		expect(strays()).toBeLessThan(WHOLE)
	end)

	it("walk in one piece when only the nearest are animated", function()
		start()
		local view = require(BeastView) :: any
		view.setDetail("Low")
		expect(strays()).toBeLessThan(WHOLE)
	end)
end)

-- Where each part of the drawings of the pen is from the pivot of its drawing.
local function shapes(): { [BasePart]: CFrame }
	local found: { [BasePart]: CFrame } = {}
	for _, drawing in PenHarness.drawingsOf(harness, 1) do
		for _, part in drawing:GetChildren() do
			if part:IsA("BasePart") then
				found[part] = drawing:GetPivot():ToObjectSpace(part.CFrame)
			end
		end
	end
	return found
end

describe("Herd blocks", function()
	it("walk and hop in one piece", function()
		ClientHarness.boot(harness)
		local coins = PenHarness.coins(PenHarness.Own, 0)
		-- Few enough to be all on the ring: those that sleep breathe, and their body swells.
		PenHarness.plotWith(harness, 1, coins, PenHarness.alike("meadow_rare", 5))
		PenHarness.cameraNear(harness, 1, 20)
		ClientHarness.check(harness)
		local before, loose = shapes(), 0
		for _ = 1, PenHarness.Cycle * 60 do
			ClientHarness.advance(harness, PenHarness.Frame)
		end
		for part, at in shapes() do
			loose += if at:FuzzyEq(before[part], 1e-2) then 0 else 1
		end
		expect(next(before) ~= nil).toBe(true)
		expect(loose).toBe(0)
	end)
end)

-- How many drawings of the pen are creatures.
local function count(): number
	local creatures, drawings = 0, PenHarness.drawingsOf(harness, 1)
	for _, drawing in drawings do
		creatures += if drawing:FindFirstChild("FarStand") then 1 else 0
	end
	return creatures
end

-- Has the meshes wait for the function it returns.
local function hold(): () -> ()
	local arrived = false
	harness.createMeshPart = function(meshId: string): BasePart
		while not arrived do
			task.wait()
		end
		local part = Instance.new("Part")
		part.Name = meshId
		return part
	end
	return function()
		arrived = true
		Stage.waitFor(function(): boolean
			ClientHarness.check(harness)
			return count() > 0
		end)
	end
end

describe("Herd whose meshes come late", function()
	it("wears blocks until they arrive and the creature from then on, where it was", function()
		local arrive = hold()
		start()
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(30)
		expect(count()).toBe(0)
		local before: { Vector3 } = {}
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			table.insert(before, drawing:GetPivot().Position)
		end

		arrive()

		expect(#PenHarness.drawingsOf(harness, 1)).toBe(30)
		expect(count()).toBe(30)
		for _, drawing in PenHarness.drawingsOf(harness, 1) do
			local nearest = math.huge
			for _, at in before do
				nearest = math.min(nearest, (drawing:GetPivot().Position - at).Magnitude)
			end
			-- It may have walked during the looks at the pen, and no more.
			expect(nearest).toBeLessThan(2)
		end
	end)
end)

describe("The spare blocks of a herd whose meshes come late", function()
	it("throws away the blocks it kept for later once they arrive", function()
		local arrive = hold()
		start()
		local model = assert(harness.serverRoot:FindFirstChild("Plot1"), "no plot") :: Model
		local before = PenHarness.drawingsOf(harness, 1)
		PenHarness.show(model, 1, PenHarness.alike("meadow_common", 20))
		ClientHarness.check(harness)
		arrive()

		expect(count()).toBe(20)
		local left = 0
		for _, drawing in before do
			left += #drawing:GetChildren()
		end
		expect(left).toBe(0)
	end)

	it("throws away the spare blocks no beast in a pen is like any more", function()
		local arrive = hold()
		start()
		local model = assert(harness.serverRoot:FindFirstChild("Plot1"), "no plot") :: Model
		local plain, golden =
			PenHarness.alike("meadow_common", 3), PenHarness.alike("meadow_common", 3)
		for _, beast in golden do
			beast.mutation = "Golden"
		end
		PenHarness.show(model, 1, golden)
		ClientHarness.check(harness)
		local before = PenHarness.drawingsOf(harness, 1)
		expect(#before).toBe(3)
		PenHarness.show(model, 1, plain)
		ClientHarness.check(harness)
		arrive()

		local left = 0
		for _, drawing in before do
			left += #drawing:GetChildren()
		end
		expect(left).toBe(0)
	end)
end)
