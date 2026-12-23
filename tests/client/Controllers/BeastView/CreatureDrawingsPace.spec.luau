--!strict
-- Tests for how often the drawings of the creatures move: every frame near the camera, one of every two
-- some way off, and first those that go somewhere when there are too many.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView

local HERE = Vector3.new(0, 500, 0)
local FRAME = 1 / 60

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local root: Folder

local function boot(maxAnimated: number?)
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = { meadow_common = FakeCreature },
		createMeshPart = function(meshId: string): BasePart
			local made = Instance.new("Part")
			made.Name = meshId
			return made
		end,
		maxAnimated = maxAnimated,
	})
	CreatureDrawings.load(function() end)
	task.wait()
end

-- A drawing of the fake creature whose body is `studs` in front of HERE.
local function drawn(studs: number): Model
	local drawing = assert(
		CreatureDrawings.build({ name = "beast", species = "meadow_common", clip = "Sleep" }),
		"expected a drawing"
	)
	drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -studs)))
	drawing.Parent = root
	return drawing
end

local function part(drawing: Model, name: string): BasePart
	return drawing:FindFirstChild(name) :: BasePart
end

beforeEach(function()
	jest.resetModules()
	root = Instance.new("Folder")
	root.Parent = Workspace
end)

afterEach(function()
	root:Destroy()
end)

-- In which of `frames` frames each drawing turned its head.
local function turns(drawings: { Model }, frames: number): { { boolean } }
	local found: { { boolean } } = {}
	for _ = 1, frames do
		local before = {}
		for index, drawing in drawings do
			before[index] = part(drawing, "Head").CFrame
		end
		CreatureDrawings.step(FRAME, HERE)
		local moved = {}
		for index, drawing in drawings do
			moved[index] = part(drawing, "Head").CFrame ~= before[index]
		end
		table.insert(found, moved)
	end
	return found
end

describe("CreatureDrawings some way off", function()
	it("moves them in one of every two frames, half of them in each", function()
		boot()
		local far = CreatureView.EveryFrameStuds + 10
		local drawings = { drawn(10), drawn(far), drawn(far) }
		CreatureDrawings.step(FRAME, HERE)
		CreatureDrawings.step(FRAME, HERE)
		for _, moved in turns(drawings, 10) do
			expect(moved[1]).toBe(true)
			expect(moved[2]).toBe(not moved[3])
		end
	end)

	it("loses no time on the frames it skips", function()
		boot()
		local near, far = drawn(10), drawn(CreatureView.EveryFrameStuds + 10)
		-- The nod goes one way for a second: at its half, a degree and a half per frame.
		for _ = 1, 30 do
			CreatureDrawings.step(FRAME, HERE)
		end
		local a, b = part(near, "Head").CFrame, part(far, "Head").CFrame
		expect(math.deg(a.LookVector:Angle(b.LookVector))).toBeLessThan(1.6)
	end)
end)

describe("CreatureDrawings that somebody moves some way off", function()
	it("follows one that somebody moves in the same frame", function()
		boot()
		local far = CreatureView.EveryFrameStuds + 10
		local drawings = { drawn(far), drawn(far) }
		for at = 1, 6 do
			local place = HERE + Vector3.new(at, 0, -far)
			for _, drawing in drawings do
				(drawing.PrimaryPart :: BasePart).CFrame = CFrame.new(place)
			end
			CreatureDrawings.step(FRAME, HERE)
			for _, drawing in drawings do
				expect(part(drawing, "Body").Position:FuzzyEq(place, 1e-3)).toBe(true)
			end
		end
	end)
end)

describe("CreatureDrawings over the limit", function()
	it("moves first those that go somewhere, however far", function()
		boot(1)
		local still, going = drawn(5), drawn(20)
		CreatureDrawings.play(still, "Idle")
		CreatureDrawings.play(going, "Run")
		-- It wakes up first, before it goes.
		for _ = 1, 3 do
			CreatureDrawings.step(1, HERE)
		end
		local before = part(going, "Body").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(CreatureDrawings.clipOf(going)).toBe("Run")
		expect(part(going, "Body").CFrame).never.toBe(before)
	end)

	it("does nothing with one that is out of the world", function()
		boot(1)
		local spare, shownOne = drawn(5), drawn(20)
		spare.Parent = nil
		CreatureDrawings.step(FRAME, HERE)
		local a, b = part(spare, "Head").CFrame, part(shownOne, "Head").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(part(spare, "Head").CFrame).toBe(a)
		expect(part(shownOne, "Head").CFrame).never.toBe(b)
	end)
end)
