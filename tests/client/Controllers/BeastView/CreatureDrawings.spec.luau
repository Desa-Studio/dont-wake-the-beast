--!strict
-- Tests for the drawings of the creatures that have a model of their own: their templates, their
-- two levels of drawing and their animation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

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
local warnings: { string }
local ready: { string }
local failing: string?

local function boot(maxAnimated: number?, creature: any?)
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = { meadow_common = creature or FakeCreature },
		createMeshPart = function(meshId: string): BasePart
			if meshId == failing then
				error("no such mesh")
			end
			local part = Instance.new("Part")
			part.Name = meshId
			return part
		end,
		maxAnimated = maxAnimated,
		warn = function(message: string)
			table.insert(warnings, message)
		end,
	})
	CreatureDrawings.load(function(species: string)
		table.insert(ready, species)
	end)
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

local function shown(drawing: Model, name: string): boolean
	return part(drawing, name).Transparency == 0
end

beforeEach(function()
	jest.resetModules()
	warnings, ready, failing = {}, {}, nil
	root = Instance.new("Folder")
	root.Parent = Workspace
end)

afterEach(function()
	root:Destroy()
end)

describe("CreatureDrawings parts", function()
	it("says there is nothing to move while there are no drawings", function()
		boot()
		expect(CreatureDrawings.any()).toBe(false)
		local drawing = drawn(10)
		expect(CreatureDrawings.any()).toBe(true)
		CreatureDrawings.release(drawing)
		expect(CreatureDrawings.any()).toBe(false)
	end)

	it("builds one part per piece and the two far meshes, all out of physics", function()
		boot()
		local drawing = drawn(10)
		for _, name in { "Body", "Head", "Eyes", "FarSleep", "FarStand" } do
			local made = part(drawing, name)
			expect(made.Anchored).toBe(true)
			expect(made.CanCollide).toBe(false)
			expect(made.CanQuery).toBe(false)
			expect(made.CanTouch).toBe(false)
		end
		expect(drawing.PrimaryPart).never.toBeNil()
	end)
end)

describe("CreatureDrawings glow", function()
	it("makes a glow piece neon, as bright as its glow level says", function()
		boot()
		local eyes = part(drawn(10), "Eyes")
		expect(eyes.Material).toBe(Enum.Material.Neon)
		-- The fake's eyes glow at half: the grey dims the colours of the mesh. A part keeps its
		-- colour in 255 steps, so the half is not exact.
		expect(eyes.Color.R).toBeCloseTo(0.5, 2)
		expect(eyes.Color.G).toBeCloseTo(0.5, 2)
		expect(eyes.Color.B).toBeCloseTo(0.5, 2)
		local body = part(drawn(10), "Body")
		expect(body.Material).never.toBe(Enum.Material.Neon)
		expect(body.Color).toBe(Color3.new(1, 1, 1))
	end)

	it("draws a glow piece whose level is zero like any other piece", function()
		local pieces = table.clone(FakeCreature.Pieces) :: { any }
		for index, piece in pieces do
			if piece.Name == "Eyes" then
				local dull = table.clone(piece)
				dull.GlowLevel = 0
				pieces[index] = dull
			end
		end
		local creature = table.clone(FakeCreature) :: any
		creature.Pieces = pieces
		boot(nil, creature)
		local eyes = part(drawn(10), "Eyes")
		expect(eyes.Material).toBe(CreatureView.Material)
		expect(eyes.Color).toBe(Color3.new(1, 1, 1))
	end)
end)

describe("CreatureDrawings levels", function()
	it("shows the pieces of a near drawing and the far mesh of a far one", function()
		boot()
		local near, far = drawn(10), drawn(200)
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(near, "Body")).toBe(true)
		expect(shown(near, "FarSleep")).toBe(false)
		expect(shown(far, "Body")).toBe(false)
		expect(shown(far, "FarSleep")).toBe(true)
		expect(shown(far, "FarStand")).toBe(false)
	end)

	it("shows the standing far mesh of a far drawing that is awake", function()
		boot()
		local far = drawn(200)
		CreatureDrawings.play(far, "Idle")
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(far, "FarStand")).toBe(true)
		expect(shown(far, "FarSleep")).toBe(false)
	end)

	it("does not flicker inside the margin of the switch", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.step(FRAME, HERE)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -(CreatureView.SwitchStuds + 2))))
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(drawing, "Body")).toBe(true)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -(CreatureView.SwitchStuds + 20))))
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(drawing, "Body")).toBe(false)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(0, 0, -(CreatureView.SwitchStuds - 2))))
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(drawing, "Body")).toBe(false)
	end)
end)

describe("CreatureDrawings animation", function()
	it("stands the pieces on the ground under the middle of the server's body", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.step(FRAME, HERE)
		-- The body is 2 studs tall, so the ground is 1 under its middle; the body piece's own
		-- middle is at its pivot, 1 over the ground.
		local middle = HERE + Vector3.new(0, 0, -10)
		expect(part(drawing, "Body").Position:FuzzyEq(middle, 1e-3)).toBe(true)
		expect(part(drawing, "Head").Position:FuzzyEq(middle + Vector3.new(0, 0, -1.5), 1e-2)).toBe(
			true
		)
	end)

	it("stands on the ground under a body of the height it is told", function()
		boot()
		-- The server's body is not the creature's yet: here it is 4 studs tall, so the ground is 2
		-- under its middle and the body piece, 1 over the ground, is 1 under it.
		local drawing = assert(
			CreatureDrawings.build({ name = "beast", species = "meadow_common", clip = "Sleep" }, 4),
			"no drawing"
		)
		drawing:PivotTo(CFrame.new(HERE))
		drawing.Parent = root
		CreatureDrawings.step(FRAME, HERE)
		expect(part(drawing, "Body").Position:FuzzyEq(HERE + Vector3.new(0, -1, 0), 1e-3)).toBe(
			true
		)
	end)
end)

describe("CreatureDrawings movement", function()
	it("moves the pieces with the clip and follows the drawing when it is moved", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.step(FRAME, HERE)
		local before = part(drawing, "Head").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(part(drawing, "Head").CFrame.LookVector:FuzzyEq(before.LookVector, 1e-3)).toBe(false)
		drawing:PivotTo(CFrame.new(HERE + Vector3.new(5, 0, -10)))
		CreatureDrawings.step(FRAME, HERE)
		expect(part(drawing, "Body").Position:FuzzyEq(HERE + Vector3.new(5, 0, -10), 1e-3)).toBe(
			true
		)
	end)

	it("moves only the nearest drawings when there are more than it may animate", function()
		boot(1)
		local nearest, other = drawn(5), drawn(20)
		CreatureDrawings.step(FRAME, HERE)
		local a, b = part(nearest, "Head").CFrame, part(other, "Head").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(part(nearest, "Head").CFrame.LookVector:FuzzyEq(a.LookVector, 1e-3)).toBe(false)
		expect(part(other, "Head").CFrame.LookVector:FuzzyEq(b.LookVector, 1e-3)).toBe(true)
	end)
end)

describe("CreatureDrawings from one frame to the next", function()
	it("moves whichever is nearest in each frame, however many were built before it", function()
		boot(2)
		local studs = { 50, 40, 30, 20, 10 }
		local built, heads = {}, {}
		for index, far in studs do
			built[index] = drawn(far)
		end
		-- Which drawings turned their head in a step of half a second seen from `camera`.
		local function moved(camera: Vector3): { boolean }
			for index, drawing in built do
				heads[index] = part(drawing, "Head").CFrame
			end
			CreatureDrawings.step(0.5, camera)
			local turned = {}
			for index, drawing in built do
				local now = part(drawing, "Head").CFrame.LookVector
				turned[index] = not now:FuzzyEq(heads[index].LookVector, 1e-3)
			end
			return turned
		end
		expect(moved(HERE)).toEqual({ false, false, false, true, true })
		expect(moved(HERE - Vector3.new(0, 0, 60))).toEqual({ true, true, false, false, false })
	end)

	it("does not move a drawing that was released after it moved", function()
		boot()
		local kept, released = drawn(20), drawn(10)
		CreatureDrawings.step(FRAME, HERE)
		CreatureDrawings.release(released)
		local still, before = part(released, "Head").CFrame, part(kept, "Head").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(part(released, "Head").CFrame).toBe(still)
		expect(part(kept, "Head").CFrame.LookVector:FuzzyEq(before.LookVector, 1e-3)).toBe(false)
	end)

	it("hides the snore bubble of a drawing left far away, and blows it again near", function()
		boot()
		local drawing = drawn(10)
		local bubble = part(drawing, "Bubble")
		CreatureDrawings.step(0.5, HERE)
		expect(bubble.Transparency).toBe(CreatureView.BubbleThrough)
		CreatureDrawings.step(FRAME, HERE + Vector3.new(0, 0, 200))
		expect(bubble.Transparency).toBe(1)
		CreatureDrawings.step(FRAME, HERE)
		expect(bubble.Transparency).toBe(CreatureView.BubbleThrough)
	end)
end)

describe("CreatureDrawings clips", function()
	it("hides what the clip hides", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(drawing, "Eyes")).toBe(false)
		CreatureDrawings.play(drawing, "Idle")
		CreatureDrawings.step(FRAME, HERE)
		expect(shown(drawing, "Eyes")).toBe(true)
	end)

	it("wakes up once before the clip it was asked for", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.play(drawing, "Run")
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		CreatureDrawings.step(0.6, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Awake")
		CreatureDrawings.step(0.6, HERE)
		expect(CreatureDrawings.clipOf(drawing)).toBe("Run")
	end)

	it("blows the snore bubble at the snout while it sleeps", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.step(0.5, HERE)
		local bubble = part(drawing, "Bubble")
		expect(bubble.Transparency).toBe(CreatureView.BubbleThrough)
		expect(bubble.Size.X).toBeCloseTo(0.3, 2)
		CreatureDrawings.play(drawing, "Idle")
		CreatureDrawings.step(FRAME, HERE)
		expect(bubble.Transparency).toBe(1)
	end)

	it("blows a bubble that lets the snout be seen, and only the bubble is so", function()
		boot()
		local drawing = drawn(10)
		CreatureDrawings.step(0.5, HERE)
		local bubble = part(drawing, "Bubble")
		expect(bubble.Transparency).toBeGreaterThanOrEqual(0.4)
		expect(bubble.Transparency).toBeLessThanOrEqual(0.6)
		expect(bubble.Reflectance).toBeCloseTo(CreatureView.BubbleShine, 4)
		expect(part(drawing, "Head").Transparency).toBe(0)
	end)
end)

describe("CreatureDrawings asked for Awake itself", function()
	it("gets up once and stays up, with a body to sleep in or without it", function()
		for _, creature in { FakeCreature, FakeSleeper } do
			boot(nil, creature)
			local drawing = drawn(10)
			CreatureDrawings.play(drawing, "Awake")
			-- Awake lasts a second, and ends with the head turned a quarter to the side.
			for _ = 1, 5 do
				CreatureDrawings.step(0.3, HERE)
			end
			expect(math.abs(part(drawing, "Head").CFrame.LookVector.X)).toBeCloseTo(1, 3)
		end
	end)
end)

describe("CreatureDrawings ownership", function()
	it("leaves a drawing that is not animated in its sleeping pose", function()
		boot()
		local still = assert(
			CreatureDrawings.build({ name = "carried", species = "meadow_common" }),
			"expected a drawing"
		)
		still.Parent = root
		local before = part(still, "Head").CFrame
		CreatureDrawings.step(0.5, HERE)
		expect(part(still, "Head").CFrame).toBe(before)
		expect(shown(still, "Eyes")).toBe(false)
		expect(CreatureDrawings.clipOf(still)).toBeNil()
	end)

	it("forgets a drawing that is released or destroyed", function()
		boot()
		local released, destroyed = drawn(10), drawn(10)
		CreatureDrawings.release(released)
		destroyed:Destroy()
		task.wait()
		expect(CreatureDrawings.clipOf(released)).toBeNil()
		expect(CreatureDrawings.clipOf(destroyed)).toBeNil()
	end)
end)
