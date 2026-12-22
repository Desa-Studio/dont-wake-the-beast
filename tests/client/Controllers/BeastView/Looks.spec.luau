--!strict
-- Tests for the look of each species in BeastView: its own blocks, with a neon accent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local MEADOW = { "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" }
local CARRIER = 8000000002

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

-- A beast's model as the server builds it, `offset` studs from the local character, with the
-- attributes `attributes` on top of the harness's.
local function beastOf(
	target: ClientHarness.Harness,
	state: string,
	offset: Vector3,
	attributes: { [string]: unknown }
): Model
	local model = ClientHarness.beast(target, state, offset)
	for name, value in attributes do
		model:SetAttribute(name, value)
	end
	return model
end

-- The drawing of `model` in the folder BeastViews, if there is one.
local function drawingOf(target: ClientHarness.Harness, model: Model): Model?
	local views = target.viewRoot:FindFirstChild("BeastViews")
	local drawing = views and views:FindFirstChild(model.Name)
	return if drawing and drawing:IsA("Model") then drawing else nil
end

-- The drawing of a sleeping beast of `species`, `slot` beasts along a row.
local function drawn(species: string, slot: number): Model
	local model = beastOf(harness, "Sleeping", Vector3.new(slot * 10, 0, 0), { Species = species })
	ClientHarness.check(harness)
	return assert(drawingOf(harness, model), `expected a drawing of {species}`)
end

-- A drawing of `species` that does not breathe, whose blocks keep the size of its look.
local function still(species: string): Model
	return ctx.BeastView.buildDrawing({ name = "still", species = species })
end

-- Whether `drawing` has a neon block in `accent`, or in any color when `accent` is nil.
local function hasNeon(drawing: Model, accent: Color3?): boolean
	for _, part in drawing:GetChildren() do
		local isNeon = part:IsA("BasePart") and part.Material == Enum.Material.Neon
		if isNeon and (accent == nil or (part :: BasePart).Color == accent) then
			return true
		end
	end
	return false
end

-- The colors of the neon blocks of `drawing`.
local function neonColors(drawing: Model): { Color3 }
	local colors = {}
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
			table.insert(colors, part.Color)
		end
	end
	return colors
end

-- The drawing of a sleeping `species` beast with `mutation`, `slot` beasts along a row.
local function drawnMutated(species: string, mutation: string, slot: number): Model
	local attributes = { Species = species, Mutation = mutation }
	local model = beastOf(harness, "Sleeping", Vector3.new(slot * 10, 0, 0), attributes)
	ClientHarness.check(harness)
	return assert(drawingOf(harness, model), `expected a drawing of a {mutation} {species}`)
end

-- The names and sizes of the blocks of `drawing`, in one text.
local function shapeOf(drawing: Model): string
	local blocks = {}
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(blocks, `{part.Name}:{part.Size}`)
		end
	end
	table.sort(blocks)
	return table.concat(blocks, ";")
end

local function countOf(set: { [string]: boolean }): number
	local count = 0
	for _ in set do
		count += 1
	end
	return count
end

-- The names and sizes of `blocks`, in the text of `shapeOf`; the default ones of Config/BeastLook
-- when none are given.
local function shapeOfBlocks(blocks: { BeastLook.Block }?): string
	local names = {}
	for _, block in blocks or BeastLook.Blocks do
		table.insert(names, `{block.Name}:{block.Size}`)
	end
	table.sort(names)
	return table.concat(names, ";")
end

describe("BeastView looks", function()
	it("draws each Meadow species with its own blocks and a neon accent", function()
		local shapes: { [string]: boolean } = {}
		for slot, species in MEADOW do
			local drawing, look = drawn(species, slot), BeastLook.Species[species]
			expect(#drawing:GetChildren()).toBe(#look.Blocks)
			expect(hasNeon(drawing, look.Accent)).toBe(true)
			shapes[shapeOf(drawing)] = true
		end
		expect(countOf(shapes)).toBe(#MEADOW)
	end)

	it("turns and shapes each block as its look says, around the body", function()
		local model = beastOf(harness, "Sleeping", Vector3.zero, { Species = "swamp_epic" })
		ClientHarness.check(harness)
		local drawing = assert(drawingOf(harness, model), "expected a drawing")
		local body = assert(model.PrimaryPart, "expected the body")
		local parts = drawing:GetChildren() :: { any }
		local shaped = 0
		for index, block in BeastLook.Species.swamp_epic.Blocks do
			local tilt = block.Tilt or Vector3.zero
			local turn =
				CFrame.fromOrientation(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z))
			local expected = body.CFrame * CFrame.new(block.Offset) * turn
			expect(parts[index].CFrame:FuzzyEq(expected, 1e-3)).toBe(true)
			expect(parts[index].Shape).toBe(block.Shape or Enum.PartType.Block)
			shaped += if block.Shape then 1 else 0
		end
		expect(shaped > 0).toBe(true)
	end)

	it("draws an unknown species with the default look", function()
		local drawing = still("swamp_unknown")

		expect(shapeOf(drawing)).toBe(shapeOfBlocks())
		expect(hasNeon(drawing, nil)).toBe(false)
	end)
end)

describe("BeastView mutation looks", function()
	it("paints a Golden beast's accent gold, in Neon", function()
		local gold = BeastLook.Mutations.Golden.Accent
		for slot, species in MEADOW do
			local colors = neonColors(drawnMutated(species, "Golden", slot))
			expect(#colors > 0).toBe(true)
			for _, color in colors do
				expect(color).toEqual(gold)
			end
		end
	end)

	it("marks a mutated beast with one more neon block than its species draws", function()
		local look = BeastLook.Species.meadow_epic
		local drawing = drawnMutated("meadow_epic", "Shadow", 1)

		expect(#drawing:GetChildren()).toBe(#look.Blocks + 1)
		expect(#neonColors(drawing)).toBe(#neonColors(drawn("meadow_epic", 2)) + 1)
	end)

	it("draws a beast without mutation as before", function()
		local look = BeastLook.Species.meadow_common
		local drawing = still("meadow_common")

		expect(shapeOf(drawing)).toBe(shapeOfBlocks(look.Blocks))
		for _, color in neonColors(drawing) do
			expect(color).toEqual(look.Accent)
		end
	end)

	it("draws a carried Crystal beast with its accent in its carrier's arms", function()
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
		model:SetAttribute("Carrier", CARRIER)
		model:SetAttribute("Mutation", "Crystal")
		ClientHarness.character(harness, CARRIER, harness.here + Vector3.new(0, 0, 20))
		ClientHarness.check(harness)
		local found = harness.viewRoot:FindFirstChild(model.Name, true)
		assert(found and found:IsA("Model"), "expected the drawing")
		local drawing: Model = found

		local colors = neonColors(drawing)
		expect(#colors > 0).toBe(true)
		for _, color in colors do
			expect(color).toEqual(BeastLook.Mutations.Crystal.Accent)
		end
	end)
end)
