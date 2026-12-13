--!strict
-- Tests for the look of each species in BeastView: its own blocks, with a neon accent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local MEADOW = { "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" }

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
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

-- The names and sizes of the default blocks of Config/BeastLook, in the text of `shapeOf`.
local function defaultShape(): string
	local blocks = {}
	for _, block in BeastLook.Blocks do
		table.insert(blocks, `{block.Name}:{block.Size}`)
	end
	table.sort(blocks)
	return table.concat(blocks, ";")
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

	it("draws an unknown species with the default look", function()
		local drawing = drawn("swamp_unknown", 1)

		expect(shapeOf(drawing)).toBe(defaultShape())
		expect(hasNeon(drawing, nil)).toBe(false)
	end)
end)
