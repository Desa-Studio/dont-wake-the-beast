--!strict
-- Tests for Expressions: a creature near the camera has a face that goes with how it is, on its head or on its
-- sleeping body, and moves with it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Expressions)
local CreatureFaces = require(ReplicatedStorage.Shared.Config.Faces)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FRAME = 1 / 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	harness.faces = CreatureFaces
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function play(seconds: number)
	for _ = 1, math.ceil(seconds / FRAME) do
		harness.frame:Fire(FRAME)
	end
end

-- A drawing that plays `clip`, `studs` from the camera.
local function playing(clip: string, studs: number): Model
	local drawing =
		ctx.BeastView.buildDrawing({ name = "asked", species = "meadow_common", clip = clip })
	drawing:PivotTo(CFrame.new(harness.here + Vector3.new(0, 0, -studs)))
	drawing.Parent = harness.viewRoot
	play(0.1)
	return drawing
end

-- The blocks of the face of `drawing` of that name that show.
local function shown(drawing: Model, name: string): { BasePart }
	local found: { BasePart } = {}
	local face = drawing:FindFirstChild("Face")
	for _, part in if face then face:GetChildren() else {} do
		if part:IsA("BasePart") and part.Name == name and part.Transparency < 1 then
			table.insert(found, part)
		end
	end
	return found
end

-- How many eyes of `drawing` are open: a shut one has no pupil.
local function open(drawing: Model): number
	return #shown(drawing, "Pupil")
end

describe("The face of a creature", function()
	it("is shut asleep and has both eyes open awake, instead of its own", function()
		local drawing = playing("Sleep", 10)
		expect(#shown(drawing, "Globe")).toBeGreaterThan(0)
		expect(open(drawing)).toBe(0)

		ctx.BeastView.playDrawing(drawing, "Idle")
		play(2)
		expect(open(drawing)).toBe(2)
		expect(#shown(drawing, "Lid")).toBe(0)
		expect((drawing:FindFirstChild("Eyes") :: BasePart).Transparency).toBe(1)
	end)

	it("goes with the head in the same frame, out of the reach of who moves it", function()
		local drawing = playing("Idle", 10)
		play(0.5)
		local head = drawing:FindFirstChild("Head") :: BasePart
		local globe = shown(drawing, "Globe")[1]
		expect(globe.Anchored).toBe(false)
		local before = head.CFrame:ToObjectSpace(globe.CFrame)

		local pivot = drawing:GetPivot() * CFrame.new(3, 0, 0) * CFrame.Angles(0, 1, 0)
		ctx.BeastView.placeDrawings({ drawing }, { pivot })
		harness.frame:Fire(FRAME)

		local now = head.CFrame:ToObjectSpace(globe.CFrame)
		expect((now.Position - before.Position).Magnitude).toBeLessThan(0.01)
		expect((globe.Position - pivot.Position).Magnitude).toBeLessThan(3)
	end)

	for _, clip in { "Sleep", "Idle" } do
		it(`leaves no block loose, shown or not, on one that starts in {clip}`, function()
			local drawing = playing(clip, 10)
			local face = assert(drawing:FindFirstChild("Face"), "it has no face")
			expect(#face:GetChildren()).toBe(10)
			for _, part in face:GetChildren() do
				local joint = assert(part:FindFirstChildOfClass("Weld"), "it has no weld")
				local base = assert(joint.Part0, `its {part.Name} hangs from nothing`)
				expect(base.Anchored).toBe(true)
			end
		end)
	end
end)

describe("The face of a creature as it changes", function()
	it("wears the colours of its mutation", function()
		local tints = CreatureFaces.meadow_common.Tints
		for _, mutation in { "Golden", "Shadow" } do
			local drawing = ctx.BeastView.buildDrawing({
				name = "asked",
				species = "meadow_common",
				mutation = mutation,
				clip = "Idle",
			})
			drawing:PivotTo(CFrame.new(harness.here + Vector3.new(0, 0, -10)))
			drawing.Parent = harness.viewRoot
			play(0.1)
			expect(shown(drawing, "Brow")[1].Color).toBe(tints[mutation].Brow)
			drawing:Destroy()
		end
		expect(tints.Golden.Brow).never.toEqual(tints.Shadow.Brow)
	end)
end)

describe("The brow of a face", function()
	it("has its brow as far out of the skin as its seat says", function()
		-- How far out of the globe the brow is, on a creature whose seats say `brow`.
		local function outOf(brow: number): number
			local face = CreatureFaces.meadow_common
			local eyes = {}
			for index, eye in face.Eyes do
				eyes[index] = table.clone(eye) :: any
				eyes[index].Seat = table.clone(eye.Seat)
				eyes[index].Seat.Brow = brow
			end
			ClientHarness.destroy(harness)
			jest.resetModules()
			harness = ClientHarness.new()
			harness.creatures = { meadow_common = FakeSleeper }
			harness.faces =
				{ meadow_common = { Tint = face.Tint, Tints = face.Tints, Eyes = eyes } }
			ctx = ClientHarness.boot(harness)
			task.wait()
			local drawing = playing("Idle", 10)
			local head = drawing:FindFirstChild("Head") :: BasePart
			local apart = shown(drawing, "Brow")[1].Position - shown(drawing, "Globe")[1].Position
			return head.CFrame:VectorToObjectSpace(apart):Dot(face.Eyes[1].Seat.Out)
		end
		expect(outOf(0.5) - outOf(0)).toBeCloseTo(0.5, 2)
	end)
end)

describe("The face of a creature that grows", function()
	it("grows with its creature", function()
		local drawing = playing("Idle", 10)
		local before = shown(drawing, "Globe")[1].Size.X
		drawing:ScaleTo(2)
		play(0.1)
		expect(shown(drawing, "Globe")[1].Size.X).toBeCloseTo(before * 2, 3)
	end)
end)

describe("The face of a creature by how far it is", function()
	it("is not there from far, where it has the eyes it is made with", function()
		local drawing = playing("Idle", 10)
		harness.here += Vector3.new(0, 0, 500)
		play(0.1)
		expect(drawing:FindFirstChild("Face")).toBeNil()

		harness.here -= Vector3.new(0, 0, 500)
		play(0.1)
		expect(open(drawing)).toBe(2)
	end)

	it("is on the nearest ones only", function()
		local count = 0
		local drawings: { Model } = {}
		for index = 1, Config.MaxShown + 5 do
			table.insert(drawings, playing("Idle", 5 + index))
		end
		for _, drawing in drawings do
			count += if drawing:FindFirstChild("Face") then 1 else 0
		end
		expect(count).toBe(Config.MaxShown)
		expect(drawings[1]:FindFirstChild("Face")).never.toBeNil()
	end)
end)

describe("The cost of the faces", function()
	it("is made one a frame when many come near at once", function()
		local drawings: { Model } = {}
		for index = 1, 4 do
			local spec = { name = "asked", species = "meadow_common", clip = "Idle" }
			local drawing = ctx.BeastView.buildDrawing(spec)
			drawing:PivotTo(CFrame.new(harness.here + Vector3.new(0, 0, -5 - index)))
			drawing.Parent = harness.viewRoot
			table.insert(drawings, drawing)
		end
		for frame = 1, 4 do
			harness.frame:Fire(FRAME)
			local count = 0
			for _, drawing in drawings do
				count += if drawing:FindFirstChild("Face") then 1 else 0
			end
			expect(count).toBe(frame)
		end
	end)

	it("does not glow in Low, and is still read", function()
		local drawing = playing("Idle", 10)
		expect(shown(drawing, "Globe")[1].Material).toBe(Enum.Material.Neon)
		ctx.BeastView.setDetail("Low")
		play(0.1)
		local globe = shown(drawing, "Globe")[1]
		expect(globe.Material).never.toBe(Enum.Material.Neon)
		expect(globe.Color).toBe(CreatureFaces.meadow_common.Tint.Glow)
		expect(open(drawing)).toBe(2)
	end)
end)

local function drawingOf(model: Model): Model
	return assert(harness.viewRoot:FindFirstChild(model.Name, true), "not drawn") :: Model
end

describe("The face of a beast by what it feels", function()
	it("opens one eye when it sleeps badly in somebody's arms, and shuts it again", function()
		local carrier = 8000000002
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(10, 0, 0))
		model:SetAttribute("Species", "meadow_common")
		model:SetAttribute("Carrier", carrier)
		ClientHarness.character(harness, carrier, harness.here + Vector3.new(5, 0, 0))
		ClientHarness.check(harness)
		play(0.2)
		expect(open(drawingOf(model))).toBe(0)

		model:SetAttribute("Mood", "Restless")
		task.wait()
		play(1)
		expect(open(drawingOf(model))).toBe(1)
		expect(#shown(drawingOf(model), "Lid")).toBeGreaterThan(0)

		model:SetAttribute("Mood", "Asleep")
		task.wait()
		play(1)
		expect(open(drawingOf(model))).toBe(0)
	end)
end)

describe("The face of a beast that got away", function()
	it("sleeps again, with no fury left, once it is caught back", function()
		local carrier = 8000000002
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(10, 0, 0))
		model:SetAttribute("Species", "meadow_common")
		ClientHarness.check(harness)
		model:SetAttribute("Awake", true)
		model:SetAttribute("State", "Loose")
		task.wait()
		play(3)
		expect(open(drawingOf(model))).toBe(2)

		ClientHarness.character(harness, carrier, harness.here + Vector3.new(5, 0, 0))
		model:SetAttribute("Carrier", carrier)
		model:SetAttribute("Awake", nil)
		model:SetAttribute("State", "Carried")
		model:SetAttribute("Mood", "Asleep")
		ClientHarness.check(harness)
		task.wait()
		play(3)
		expect(#shown(drawingOf(model), "Globe")).toBeGreaterThan(0)
		expect(open(drawingOf(model))).toBe(0)
	end)

	it("is furious when it gets away: its brows come down by the snout", function()
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(10, 0, 0))
		model:SetAttribute("Species", "meadow_common")
		ClientHarness.check(harness)
		local calm = playing("Idle", 12)
		model:SetAttribute("Awake", true)
		model:SetAttribute("State", "Loose")
		task.wait()
		play(3)

		local function slit(drawing: Model): number
			local size = shown(drawing, "Pupil")[1].Size
			return size.X / size.Y
		end
		expect(open(drawingOf(model))).toBe(2)
		expect(#shown(drawingOf(model), "Lid")).toBe(2)
		expect(slit(drawingOf(model))).toBeLessThan(slit(calm) / 2)
	end)
end)

-- A drawing for a card or a film: without a clip, it sleeps still, where nothing moves nor falls.
local function still(mutation: string?): Model
	local drawing = ctx.BeastView.buildDrawing({
		name = "card",
		species = "meadow_common",
		mutation = mutation,
	})
	local port = Instance.new("ViewportFrame")
	port.Parent = harness.guiRoot
	drawing.Parent = port
	return drawing
end

describe("The face of a still drawing", function()
	it("sleeps from the moment it is built, without a frame", function()
		local drawing = still()
		expect(#shown(drawing, "Globe")).toBeGreaterThan(0)
		expect(#shown(drawing, "Brow")).toBe(#shown(drawing, "Globe"))
		expect(open(drawing)).toBe(0)
	end)

	it("is where that of a beast of the world is, and hangs from nothing", function()
		local moving, card = playing("Sleep", 10), still()
		local body = moving:FindFirstChild("SleepBody") :: BasePart
		local own = card:FindFirstChild("SleepBody") :: BasePart
		for _, name in { "Globe", "Lid", "Low", "Brow" } do
			local wanted, found = shown(moving, name)[1], shown(card, name)[1]
			local joint = assert(wanted:FindFirstChildOfClass("Weld"), "it has no weld")
			-- The one of the world breathes: its weld says where it is at rest.
			local off = joint.C0:ToObjectSpace(own.CFrame:ToObjectSpace(found.CFrame))
			expect(joint.Part0).toBe(body)
			expect(off.Position.Magnitude).toBeLessThan(0.001)
			expect((found.Size - wanted.Size).Magnitude).toBeLessThan(0.001)
			expect(found.Anchored).toBe(true)
			expect(found:FindFirstChildOfClass("Weld")).toBeNil()
		end
	end)

	it("goes with its drawing when it is placed and made bigger", function()
		local drawing = still()
		local body = drawing:FindFirstChild("SleepBody") :: BasePart
		local globe = shown(drawing, "Globe")[1]
		local before, wide = body.CFrame:ToObjectSpace(globe.CFrame).Position, globe.Size.X
		drawing:ScaleTo(2)
		drawing:PivotTo(CFrame.new(5, 6, 7) * CFrame.Angles(0, 1, 0))
		local now = body.CFrame:ToObjectSpace(globe.CFrame).Position
		expect((now - before * 2).Magnitude).toBeLessThan(0.01)
		expect(globe.Size.X).toBeCloseTo(wide * 2, 3)
	end)

	it("wears the colours of its mutation", function()
		local tints = CreatureFaces.meadow_common.Tints
		expect(shown(still("Golden"), "Brow")[1].Color).toBe(tints.Golden.Brow)
	end)

	it("carries nothing nobody sees", function()
		for _, part in (still():FindFirstChild("Face") :: Folder):GetChildren() do
			expect((part :: BasePart).Transparency).toBe(0)
		end
	end)
end)
