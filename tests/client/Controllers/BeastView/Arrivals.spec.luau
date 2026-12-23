--!strict
-- Tests for the drawings that change into the variant of their mutation: a few a frame, whichever
-- asks for it, and none at all for a variant whose data is wrong.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeMutant = require(ReplicatedStorage.Tests.fakes.FakeMutant)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- A species of this spec alone. The game's own server runs in this DataModel too, and 1 in 20 of its
-- beasts is golden: one of a species of the game would take a turn here, before the spare drawings.
local SPECIES = "arrivals_only"
local GOLD = BeastLook.Mutations.Golden.Accent
local LIMIT = CreatureView.DressedPerFrame

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- The meshes of Golden do not arrive while this is true.
local held: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { [SPECIES] = FakeMutant }
	held = true
	harness.createMeshPart = function(meshId: string): BasePart
		while held and string.find(meshId, "Golden", 1, true) do
			task.wait()
		end
		local part = Instance.new("Part")
		part:SetAttribute("Mesh", meshId)
		return part
	end
end)

afterEach(function()
	held = false
	ClientHarness.destroy(harness)
end)

local function boot()
	ctx = ClientHarness.boot(harness)
	task.wait()
end

-- A golden beast `studs` from the camera that plays `clip`, or is still without one.
local function golden(studs: number, clip: string?): Model
	local spec = { name = "golden", species = SPECIES, mutation = "Golden", clip = clip }
	local drawing = ctx.BeastView.buildDrawing(spec)
	drawing:PivotTo(CFrame.new(harness.here + Vector3.new(0, 0, -studs)))
	drawing.Parent = harness.viewRoot
	return drawing
end

local function isDressed(drawing: Model): boolean
	local body = drawing:FindFirstChild("SleepBody")
	return body ~= nil and body:GetAttribute("Mesh") == "mesh://GoldenSleepBody"
end

local function count(drawings: { Model }): number
	local found = 0
	for _, drawing in drawings do
		found += if isDressed(drawing) then 1 else 0
	end
	return found
end

-- Lets the meshes arrive, without a frame of the game meanwhile.
local function arrive()
	held = false
	for _ = 1, 5 do
		task.wait()
	end
end

local function frame()
	harness.frame:Fire(1 / 60)
end

describe("BeastView when a variant arrives", function()
	it("changes a few drawings a frame, the nearest first and the spare ones last", function()
		boot()
		local far: { Model }, near: { Model } = {}, {}
		local spare = golden(1, "Idle")
		spare.Parent = nil
		for at = 1, LIMIT do
			table.insert(far, golden(100 + at, "Idle"))
		end
		for at = 1, LIMIT do
			table.insert(near, golden(10 + at, "Idle"))
		end

		arrive()
		expect(count(near) + count(far) + count({ spare })).toBe(0)
		frame()
		expect(count(near)).toBe(LIMIT)
		expect(count(far)).toBe(0)
		frame()
		expect(count(far)).toBe(LIMIT)
		expect(isDressed(spare)).toBe(false)
		frame()
		expect(isDressed(spare)).toBe(true)
	end)

	it("changes the still ones though nothing moves", function()
		boot()
		local drawing = golden(10)
		arrive()
		frame()
		expect(isDressed(drawing)).toBe(true)
	end)

	it("has the ones that wait go on breathing, painted", function()
		boot()
		local drawings: { Model } = {}
		for at = 1, LIMIT + 1 do
			table.insert(drawings, golden(10 + at, "Sleep"))
		end
		arrive()
		frame()
		local last = drawings[LIMIT + 1]
		local body = last:FindFirstChild("SleepBody") :: BasePart
		expect(body.Color).toEqual(GOLD)
		expect(body.Transparency).toBe(0)
	end)
end)

describe("BeastView of a variant whose data is wrong", function()
	it("keeps every beast painted when a piece of it has no bone", function()
		-- Reason: the fake is read-only by type; a copy with another piece is built loosely.
		local broken: any, variant: any =
			table.clone(FakeMutant), table.clone((FakeMutant.Variants :: any).Golden)
		variant.Pieces = table.clone(variant.Pieces)
		variant.Pieces[1] = table.clone(variant.Pieces[1])
		variant.Pieces[1].Name = "Wing"
		broken.Variants = { Golden = variant }
		harness.creatures = { [SPECIES] = broken }
		boot()
		local drawings = { golden(10, "Idle"), golden(12, "Idle") }
		arrive()
		frame()
		for _, drawing in drawings do
			local body = assert(drawing:FindFirstChild("Body"), "it was left empty") :: BasePart
			expect(body.Color).toEqual(GOLD)
		end
		expect(isDressed(golden(14, "Idle"))).toBe(false)
	end)
end)
