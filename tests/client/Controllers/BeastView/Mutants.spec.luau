--!strict
-- Tests for a beast with a mutation wherever the client shows it, in a pen, in somebody's arms and
-- on the run, while the meshes of its variant are on their way and when they arrive.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PenHarness = require(ReplicatedStorage.Tests.client.PenHarness)
local FakeMutant = require(ReplicatedStorage.Tests.fakes.FakeMutant)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastViewModule = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView
local SPECIES = "meadow_common"
local OWN, FRAME = PenHarness.Own, PenHarness.Frame
local GOLD = BeastLook.Mutations.Golden.Accent
-- Every part of FakeMutant is within this of its pivot, in any clip, for a Large one too.
local WHOLE = 4

local harness: ClientHarness.Harness
-- The meshes whose name has this text do not arrive while it is set.
local held: string?

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { [SPECIES] = FakeMutant }
	held = "Golden"
	harness.createMeshPart = function(meshId: string): BasePart
		while string.find(meshId, held or "nothing is held", 1, true) do
			task.wait()
		end
		local part = Instance.new("Part")
		part:SetAttribute("Mesh", meshId)
		return part
	end
end)

afterEach(function()
	held = nil
	ClientHarness.destroy(harness)
end)

-- Whether `drawing` is of the meshes of the Golden variant.
local function isDressed(drawing: Model): boolean
	local body = drawing:FindFirstChild("SleepBody")
	return body ~= nil and body:GetAttribute("Mesh") == "mesh://GoldenSleepBody"
end

-- Whether `drawing` is the base painted gold.
local function isPainted(drawing: Model): boolean
	local body = drawing:FindFirstChild("Body")
	return body ~= nil and body:IsA("BasePart") and body.Color == GOLD
end

local function count(drawings: { Model }, test: (drawing: Model) -> boolean): number
	local found = 0
	for _, drawing in drawings do
		found += if test(drawing) then 1 else 0
	end
	return found
end

-- Lets the meshes arrive and waits until every drawing has changed, `drawing` among them.
local function arrive(drawing: Model)
	held = nil
	local deadline = os.clock() + 2
	while not isDressed(drawing) and os.clock() < deadline do
		task.wait()
		harness.frame:Fire(0)
	end
	-- They change a few a frame: these are enough for all of a herd.
	for _ = 1, 30 do
		harness.frame:Fire(0)
	end
end

-- How far from the pivot of `drawing` the part of it that shows farthest from it is.
local function loosest(drawing: Model): number
	local most, at = 0, drawing:GetPivot().Position
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part.Transparency == 0 then
			most = math.max(most, (part.Position - at).Magnitude)
		end
	end
	return most
end

-- Golden beasts, plain ones and big golden ones, in turns.
local function herd(size: number): { PenHarness.Beast }
	local kinds: { PenHarness.Beast } = {
		{ species = SPECIES, mutation = "Golden" },
		{ species = SPECIES },
		{ species = SPECIES, mutation = "Golden", size = "Large" },
	}
	local beasts = {}
	for at = 1, size do
		beasts[at] = kinds[(at - 1) % #kinds + 1]
	end
	return beasts
end

local function goldenOf(drawings: { Model }): { Model }
	local found = {}
	for _, drawing in drawings do
		if isPainted(drawing) then
			table.insert(found, drawing)
		end
	end
	return found
end

describe("A pen of mutated beasts", function()
	it(
		"shows them as creatures, painted, and changes those same drawings where they are",
		function()
			PenHarness.open(harness, OWN, herd(9))
			local drawings = PenHarness.drawingsOf(harness, 1)
			local golden = goldenOf(drawings)
			expect(#golden).toBe(6)
			local before = PenHarness.places(harness)

			arrive(golden[1])

			expect(count(PenHarness.drawingsOf(harness, 1), isDressed)).toBe(6)
			for _, drawing in golden do
				expect(isDressed(drawing)).toBe(true)
				expect(PenHarness.gone(drawing, before[drawing])).toBeLessThan(0.01)
				expect(loosest(drawing)).toBeLessThan(WHOLE)
			end
			expect(count(golden, function(drawing: Model): boolean
				return math.abs(drawing:GetScale() - 1.25) < 1e-3
			end)).toBe(3)
		end
	)

	it("has them stroll on in one piece once they have changed", function()
		PenHarness.open(harness, OWN, herd(9))
		local golden = goldenOf(PenHarness.drawingsOf(harness, 1))
		arrive(golden[1])
		local before, far, most = PenHarness.places(harness), 0, 0
		for _ = 1, 600 do
			ClientHarness.advance(harness, FRAME)
			for _, drawing in golden do
				most = math.max(most, loosest(drawing))
				far = math.max(far, PenHarness.gone(drawing, before[drawing]))
			end
		end
		expect(far).toBeGreaterThan(2)
		expect(most).toBeLessThan(WHOLE)
	end)
end)

describe("The spare drawings of a pen of mutated beasts", function()
	it("change too, out of the world", function()
		local model = PenHarness.open(harness, OWN, herd(9))
		local golden = goldenOf(PenHarness.drawingsOf(harness, 1))
		PenHarness.show(model, 1, {})
		ClientHarness.check(harness)
		expect(#PenHarness.drawingsOf(harness, 1)).toBe(0)
		arrive(golden[1])
		PenHarness.show(model, 1, herd(9))
		ClientHarness.check(harness)
		local drawings = PenHarness.drawingsOf(harness, 1)
		expect(#drawings).toBe(9)
		expect(count(drawings, isDressed)).toBe(6)
		expect(count(golden, isDressed)).toBe(6)
	end)
end)

describe("A pen of mutated beasts whose creature comes late", function()
	it("has them wear blocks with their band until then, and no block afterwards", function()
		held = "mesh://"
		PenHarness.open(harness, OWN, herd(9))
		local function banded(drawing: Model): boolean
			return drawing:FindFirstChild("MutationBand") ~= nil
		end
		expect(count(PenHarness.drawingsOf(harness, 1), banded)).toBe(6)
		held = "Golden"
		local deadline = os.clock() + 2
		repeat
			ClientHarness.check(harness)
			local drawings = PenHarness.drawingsOf(harness, 1)
		until count(drawings, banded) == 0 or os.clock() > deadline
		local drawings = PenHarness.drawingsOf(harness, 1)
		expect(count(drawings, banded)).toBe(0)
		expect(count(drawings, isPainted)).toBe(6)
	end)
end)

describe("A mutated beast in somebody's arms", function()
	it("changes in them, at the scale it is held at, and goes on with its carrier", function()
		ClientHarness.boot(harness)
		task.wait()
		local root = ClientHarness.character(harness, OWN, harness.here)
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(5, 0, 0))
		model:SetAttribute("Mutation", "Golden")
		model:SetAttribute("Size", "Large")
		model:SetAttribute("Carrier", OWN)
		ClientHarness.check(harness)
		local drawing = assert(harness.viewRoot:FindFirstChild(model.Name), "not carried") :: Model
		expect(isPainted(drawing)).toBe(true)
		local scale, pivot = drawing:GetScale(), drawing:GetPivot()

		arrive(drawing)

		expect(isDressed(drawing)).toBe(true)
		expect(drawing:GetScale()).toBeCloseTo(scale, 4)
		expect(drawing:GetPivot():FuzzyEq(pivot, 1e-3)).toBe(true)
		root.CFrame += Vector3.new(0, 0, 20)
		ClientHarness.advance(harness, FRAME)
		expect((drawing:GetPivot().Position - pivot.Position).Magnitude).toBeCloseTo(20, 2)
		expect(loosest(drawing)).toBeLessThan(WHOLE)
	end)
end)

describe("A mutated beast somebody carried before its creature was there", function()
	it("leaves its blocks in the arms once the creature arrives", function()
		held = "mesh://"
		ClientHarness.boot(harness)
		ClientHarness.character(harness, OWN, harness.here)
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(5, 0, 0))
		model:SetAttribute("Mutation", "Golden")
		model:SetAttribute("Carrier", OWN)
		ClientHarness.check(harness)
		local function drawing(): Model
			return assert(harness.viewRoot:FindFirstChild(model.Name), "not carried") :: Model
		end
		expect(drawing():FindFirstChild("MutationBand")).never.toBeNil()
		held = "Golden"
		local deadline = os.clock() + 2
		repeat
			ClientHarness.check(harness)
		until drawing():FindFirstChild("MutationBand") == nil or os.clock() > deadline
		expect(isPainted(drawing())).toBe(true)
		local alike = 0
		for _, child in harness.viewRoot:GetChildren() do
			alike += if child.Name == model.Name then 1 else 0
		end
		expect(alike).toBe(1)
	end)
end)

describe("A mutated beast on the run", function()
	it("changes without a stop and shows no more than it did", function()
		local ctx: ClientContext.ClientContext = ClientHarness.boot(harness)
		task.wait()
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(10, 0, 0))
		model:SetAttribute("Mutation", "Golden")
		ClientHarness.check(harness)
		model:SetAttribute("Awake", true)
		model:SetAttribute("State", "Loose")
		task.wait()
		-- It wakes up for a second, and then runs.
		for _ = 1, 90 do
			ClientHarness.advance(harness, FRAME)
		end
		local drawing = assert(ctx.BeastView.drawingOf(model), "no drawing")
		local drawings = require(BeastViewModule.CreatureDrawings)
		expect(drawings.clipOf(drawing)).toBe("Run")

		arrive(drawing)
		ClientHarness.advance(harness, FRAME)

		expect(ctx.BeastView.drawingOf(model)).toBe(drawing)
		expect(drawings.clipOf(drawing)).toBe("Run")
		local sleeping = drawing:FindFirstChild("SleepBody") :: BasePart
		expect(sleeping.Transparency).toBe(1)
		expect((drawing:FindFirstChild("Body") :: BasePart).Transparency).toBe(0)
	end)
end)

describe("A mutated beast on a client that shows less", function()
	it("does not glow once it has changed", function()
		local ctx: ClientContext.ClientContext = ClientHarness.boot(harness)
		task.wait()
		local spec = { name = "asked", species = SPECIES, mutation = "Golden", clip = "Idle" }
		local drawing = ctx.BeastView.buildDrawing(spec)
		drawing.Parent = harness.viewRoot
		local view = require(BeastViewModule) :: any
		view.setDetail("Low")
		arrive(drawing)
		local eyes = drawing:FindFirstChild("Eyes") :: BasePart
		expect(eyes:GetAttribute("Mesh")).toBe("mesh://GoldenEyes")
		expect(eyes.Material).never.toBe(Enum.Material.Neon)
		view.setDetail("High")
		expect(eyes.Material).toBe(Enum.Material.Neon)
	end)
end)
