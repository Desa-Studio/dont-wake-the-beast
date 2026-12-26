--!strict
-- Tests for the drawing of a creature with a mutation: with the meshes of its variant once they are
-- there, and until then, or without them, as its base painted all over in the mutation's accent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeMutant = require(ReplicatedStorage.Tests.fakes.FakeMutant)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView

local HERE = Vector3.new(0, 500, 0)
local FRAME = 1 / 60
local GOLD = BeastLook.Mutations.Golden.Accent

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local root: Folder
local warnings: { string }
local asked: { string }
local dressed: { Model }
-- The meshes of a variant do not arrive while this is true; the one named here never does.
local held: boolean
local failing: string?

local function boot()
	CreatureDrawings = require(BeastView.CreatureDrawings)
	-- Of this test alone: what fails is asked for again seconds later, when another one goes on.
	local broken, sought, told = failing, asked, warnings
	CreatureDrawings.configure({
		creatures = { mutant = FakeMutant, plain = FakeCreature },
		createMeshPart = function(meshId: string): BasePart
			table.insert(sought, meshId)
			while held and string.find(meshId, "Golden", 1, true) do
				task.wait()
			end
			if meshId == broken then
				error("no such mesh")
			end
			local part = Instance.new("Part")
			part:SetAttribute("Mesh", meshId)
			return part
		end,
		warn = function(message: string)
			table.insert(told, message)
		end,
	})
	CreatureDrawings.load(function() end, function(drawing: Model)
		table.insert(dressed, drawing)
	end)
	task.wait()
end

local function build(mutation: string?, clip: string?, size: string?, species: string?): Model
	local drawing = assert(
		CreatureDrawings.build({
			name = "beast",
			species = species or "mutant",
			mutation = mutation,
			clip = clip,
			size = size,
		}),
		"expected a drawing"
	)
	drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -10)))
	drawing.Parent = root
	return drawing
end

local function part(drawing: Model, name: string): BasePart
	return assert(drawing:FindFirstChild(name), `no {name}`) :: BasePart
end

local function meshOf(drawing: Model, name: string): unknown
	return part(drawing, name):GetAttribute("Mesh")
end

-- The mesh that is painted over with the accent of a mutation, or nil for a part that has none.
local function coatOf(drawing: Model, name: string): SpecialMesh?
	return part(drawing, name):FindFirstChildOfClass("SpecialMesh")
end

-- Lets the meshes that were held arrive, and waits until a frame has dressed a drawing.
local function arrive()
	held = false
	Stage.waitFor(function(): boolean
		CreatureDrawings.step(0, HERE)
		return #dressed > 0
	end)
end

beforeEach(function()
	jest.resetModules()
	warnings, asked, dressed = {}, {}, {}
	held, failing = false, nil
	root = Instance.new("Folder")
	root.Parent = Workspace
end)

afterEach(function()
	root:Destroy()
end)

describe("CreatureDrawings of a variant", function()
	it("draws a mutated beast with the pieces of its variant", function()
		boot()
		local drawing = build("Golden", "Idle")
		expect(meshOf(drawing, "Body")).toBe("mesh://GoldenBody")
		expect(meshOf(drawing, "SleepBody")).toBe("mesh://GoldenSleepBody")
		expect(meshOf(drawing, "FarStand")).toBe("mesh://GoldenFarStand")
		expect(part(drawing, "Eyes").Color.R).toBeCloseTo(0.25, 2)
		expect(coatOf(drawing, "Body")).toBeNil()
	end)

	it("sleeps in the body of its variant, with the size and the breath of that body", function()
		boot()
		local drawing = build("Golden", "Sleep")
		CreatureDrawings.step(0, HERE)
		expect(part(drawing, "SleepBody").Transparency).toBe(0)
		expect(part(drawing, "SleepBody").Size:FuzzyEq(Vector3.new(2, 1.5, 3), 1e-4)).toBe(true)
	end)

	it("asks for the meshes of a variant when its first beast appears, and only once", function()
		boot()
		local function golden(): number
			local count = 0
			for _, meshId in asked do
				count += if string.find(meshId, "Golden", 1, true) then 1 else 0
			end
			return count
		end
		build(nil, "Sleep")
		build("Crystal", "Sleep")
		expect(golden()).toBe(0)
		build("Golden", "Sleep")
		-- Three pieces, the two far meshes, the sleeping body and its glow.
		expect(golden()).toBe(7)
		build("Golden", "Sleep")
		expect(golden()).toBe(7)
	end)
end)

describe("CreatureDrawings of a mutation without a variant", function()
	it("draws the base creature painted in the accent of the mutation", function()
		boot()
		local drawing = build("Crystal", "Idle")
		for _, name in { "Body", "Head", "FarSleep", "FarStand", "SleepBody" } do
			expect(part(drawing, name).Color).toEqual(BeastLook.Mutations.Crystal.Accent)
			local coat = assert(coatOf(drawing, name), `{name} keeps its own colours`)
			expect(coat.MeshId).toBe(`mesh://{name}`)
		end
		expect(warnings).toEqual({})
	end)

	it("keeps what glows as it is in the base", function()
		boot()
		local drawing, base = build("Crystal", "Idle"), build(nil, "Idle")
		for _, name in { "Eyes", "SleepGlow" } do
			expect(meshOf(drawing, name)).toBe(`mesh://{name}`)
			expect(part(drawing, name).Color).toEqual(part(base, name).Color)
			expect(part(drawing, name).Material).toBe(Enum.Material.Neon)
			expect(coatOf(drawing, name)).toBeNil()
		end
	end)

	it("leaves the base as it is for a mutation nobody knows", function()
		boot()
		local drawing = build("Rainbow", "Idle")
		expect(meshOf(drawing, "Body")).toBe("mesh://Body")
		expect(coatOf(drawing, "Body")).toBeNil()
	end)

	it("paints a creature that has no variants at all", function()
		boot()
		expect(part(build("Golden", "Idle", nil, "plain"), "Body").Color).toEqual(GOLD)
	end)

	it("does not paint the beasts without a mutation", function()
		boot()
		build("Crystal", "Idle")
		expect(coatOf(build(nil, "Idle"), "Body")).toBeNil()
	end)
end)

describe("CreatureDrawings of a painted creature", function()
	it("breathes: its mesh takes the scale its own part cannot give it", function()
		boot()
		local drawing = build("Crystal", "Sleep")
		CreatureDrawings.step(0, HERE)
		local coat = assert(coatOf(drawing, "SleepBody"), "expected a painted body")
		expect(coat.Scale:FuzzyEq(Vector3.one, 1e-4)).toBe(true)
		-- The top of its breath in.
		CreatureDrawings.step(1.6, HERE)
		expect(coat.Scale:FuzzyEq(Vector3.new(1.015, 1.025, 1.015), 1e-4)).toBe(true)
	end)

	it("keeps the size of the beast as it breathes, and one that is given to it later", function()
		boot()
		local drawing = build("Crystal", "Sleep", "Large")
		CreatureDrawings.step(0, HERE)
		local coat = assert(coatOf(drawing, "SleepBody"), "expected a painted body")
		expect(coat.Scale:FuzzyEq(Vector3.one * 1.25, 1e-4)).toBe(true)
		drawing:ScaleTo(0.5)
		CreatureDrawings.step(FRAME, HERE)
		expect(coat.Scale:FuzzyEq(Vector3.one * 0.5, 0.01)).toBe(true)
	end)
end)

describe("CreatureDrawings while a variant arrives", function()
	it("draws the painted base, and dresses that same drawing when it is there", function()
		held = true
		boot()
		local drawing = build("Golden", "Sleep", "Large")
		local pivot = drawing:GetPivot()
		expect(part(drawing, "Body").Color).toEqual(GOLD)
		arrive()
		expect(dressed).toEqual({ drawing })
		expect(meshOf(drawing, "SleepBody")).toBe("mesh://GoldenSleepBody")
		expect(coatOf(drawing, "SleepBody")).toBeNil()
		expect(drawing:GetPivot():FuzzyEq(pivot, 1e-4)).toBe(true)
		expect(drawing:GetScale()).toBeCloseTo(1.25, 4)
		CreatureDrawings.step(0, HERE)
		local size = part(drawing, "SleepBody").Size
		expect(size:FuzzyEq(Vector3.new(2, 1.5, 3) * 1.25, 1e-3)).toBe(true)
		-- Nothing of the base is left in it.
		local bodies = 0
		for _, child in drawing:GetChildren() do
			bodies += if child.Name == "Body" then 1 else 0
		end
		expect(bodies).toBe(1)
	end)
end)

describe("CreatureDrawings that a variant has just dressed", function()
	it("goes on with the clip it was playing", function()
		held = true
		boot()
		local drawing = build("Golden", "Sleep")
		CreatureDrawings.play(drawing, "Run")
		CreatureDrawings.step(0.5, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		arrive()
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		-- It wakes up for one second in all, and then runs.
		CreatureDrawings.step(0.6, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Run")
	end)

	it("dresses a still drawing out of the world, as the spare ones of a pen", function()
		held = true
		boot()
		local drawing = build("Golden")
		drawing.Parent = nil
		arrive()
		expect(meshOf(drawing, "SleepBody")).toBe("mesh://GoldenSleepBody")
		expect(drawing:FindFirstChild("Head")).toBeNil()
	end)

	it("forgets a drawing that is destroyed before it arrives", function()
		held = true
		boot()
		local gone, kept = build("Golden", "Sleep"), build("Golden", "Sleep")
		gone:Destroy()
		arrive()
		expect(dressed).toEqual({ kept })
		expect(warnings).toEqual({})
	end)
end)

describe("CreatureDrawings of a variant that fails", function()
	it("keeps the painted base when a mesh of a variant fails, and says so once", function()
		failing = "mesh://GoldenHead"
		boot()
		local first, second = build("Golden", "Sleep"), build("Golden", "Sleep")
		for _, drawing in { first, second } do
			expect(part(drawing, "Body").Color).toEqual(GOLD)
			expect(coatOf(drawing, "Body")).never.toBeNil()
		end
		expect(dressed).toEqual({})
		expect(#warnings).toBe(1)
		expect((string.find(warnings[1], "Golden", 1, true))).never.toBeNil()
		expect(CreatureDrawings.has("mutant")).toBe(true)
	end)
end)

describe("CreatureDrawings of a variant with other creatures on their way", function()
	it("waits for a place as they do, and goes before those nobody drew yet", function()
		local isOpen, creatures = false, { meadow_common = FakeMutant } :: any
		-- It is of the first biome: it goes before those of none.
		-- One more than there are places.
		for index = 1, CreatureView.LoadedAtOnce + 1 do
			local copy: any = table.clone(FakeCreature)
			copy.FarSleepMeshId = `slow{index}`
			creatures[`slow{index}`] = copy
		end
		CreatureDrawings = require(BeastView.CreatureDrawings)
		CreatureDrawings.configure({
			creatures = creatures,
			createMeshPart = function(meshId: string): BasePart
				table.insert(asked, meshId)
				while not isOpen and string.find(meshId, "slow", 1, true) do
					task.wait()
				end
				return Instance.new("Part")
			end,
		})
		CreatureDrawings.load(function() end)
		Stage.waitFor(function(): boolean
			return CreatureDrawings.has("meadow_common")
		end)
		build("Golden", "Sleep", nil, "meadow_common")
		local function placeOf(what: string): number?
			for at, meshId in asked do
				if string.find(meshId, what, 1, true) then
					return at
				end
			end
			return nil
		end
		expect(placeOf("Golden")).toBeNil()
		local before = #asked
		isOpen = true
		Stage.waitFor(function(): boolean
			return CreatureDrawings.has("slow1") and #asked >= before + 7 + #FakeCreature.Pieces + 2
		end)
		expect(placeOf("Golden")).toBe(before + 1)
	end)
end)
