--!strict
-- Tests for Expressions on still drawings, those of a card or a film: asleep and with its eyes shut, where
-- there are no welds and nobody moves it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local CreatureFaces = require(ReplicatedStorage.Shared.Config.Faces)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeMutant = require(ReplicatedStorage.Tests.fakes.FakeMutant)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FRAME = 1 / 60
-- What a look at a drawing takes, however long each frame is.
local LOOK_FRAMES = 3

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Where the cards are.
local screen: Folder

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	harness.faces = CreatureFaces
	ctx = ClientHarness.boot(harness)
	screen = Instance.new("Folder")
	screen.Parent = ReplicatedStorage
	task.wait()
end)

afterEach(function()
	screen:Destroy()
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

-- A drawing for a card or a film: without a clip, it sleeps still, where nothing moves nor falls.
local function still(mutation: string?): Model
	local drawing = ctx.BeastView.buildDrawing({
		name = "card",
		species = "meadow_common",
		mutation = mutation,
	})
	local port = Instance.new("ViewportFrame")
	port.Parent = screen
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
end)

describe("What the face of a still drawing costs", function()
	it("is put one a frame when many are built at once", function()
		local drawings: { Model } = {}
		for _ = 1, 4 do
			table.insert(drawings, still())
		end
		local function count(): number
			local found = 0
			for _, drawing in drawings do
				found += if drawing:FindFirstChild("Face") then 1 else 0
			end
			return found
		end
		expect(count()).toBe(1)
		-- As many frames as faces, however long each one takes.
		for _ = 1, #drawings do
			task.wait()
		end
		expect(count()).toBe(4)
	end)

	it("waits no frame for the ones that are gone", function()
		still()
		for _ = 1, 40 do
			still():Destroy()
		end
		local last = still()
		task.wait()
		task.wait()
		expect(last:FindFirstChild("Face")).never.toBeNil()
	end)

	it("carries nothing nobody sees", function()
		for _, part in (still():FindFirstChild("Face") :: Folder):GetChildren() do
			expect((part :: BasePart).Transparency).toBe(0)
		end
	end)
end)

-- Whether the eyes of `drawing` end up showing.
local function opens(drawing: Model): boolean
	return Stage.waitFor(function(): boolean
		return #shown(drawing, "Brow") > 0
	end)
end

-- Whether the eyes of `drawing` show in half of what the engine takes to show a body for the first time, or in the
-- frames of a look when those are longer.
local function opensSoon(drawing: Model): boolean
	local frames, seconds = 0, 0
	while
		#shown(drawing, "Brow") == 0
		and (frames < LOOK_FRAMES or seconds < CreatureView.FirstSeenSeconds / 2)
	do
		seconds += RunService.Heartbeat:Wait()
		frames += 1
	end
	return #shown(drawing, "Brow") > 0
end

-- Waits twice what a body takes to be seen, for a face that must not show even so. It goes by the clock, as the
-- game counts it: a slow machine only waits longer.
local function waitsForNothing()
	task.wait(2 * CreatureView.FirstSeenSeconds + 0.1)
end

-- Waits half of what the engine takes to show a body. Whether it was not longer, on a busy machine: then what
-- is not there yet says something.
local function waitsHalf(): boolean
	local from = os.clock()
	task.wait(CreatureView.FirstSeenSeconds / 2)
	return os.clock() - from < CreatureView.FirstSeenSeconds
end

-- Boots the client again with a mesh that waits until the thread it returns goes on, and says `came`.
local function late(came: boolean): () -> ()
	ClientHarness.destroy(harness)
	jest.resetModules()
	local isHere = false
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	harness.faces = CreatureFaces
	harness.bringMesh = function(): boolean
		while not isHere do
			task.wait()
		end
		return came
	end
	ctx = ClientHarness.boot(harness)
	task.wait()
	return function()
		isHere = true
	end
end

describe("The face of a still drawing whose mesh is late", function()
	it("does not show before the body it is on", function()
		local arrive = late(true)
		local drawing = still()
		expect(#shown(drawing, "Brow")).toBe(0)
		drawing:PivotTo(CFrame.new(5, 6, 7))
		arrive()
		expect(opens(drawing)).toBe(true)
		local brow = shown(drawing, "Brow")[1]
		expect((brow.Position - Vector3.new(5, 6, 7)).Magnitude).toBeLessThan(3)
	end)

	it("gives the engine time to show the body the first time, and not the next ones", function()
		local arrive = late(true)
		local first, twin = still(), still()
		arrive()
		if waitsHalf() then
			expect(#shown(first, "Brow")).toBe(0)
			expect(#shown(twin, "Brow")).toBe(0)
		end
		expect(opens(first)).toBe(true)
		expect(opens(twin)).toBe(true)

		expect(opensSoon(still())).toBe(true)
	end)
end)

describe("The face of a still drawing in a card that is not seen yet", function()
	it("does not count the time its card is hidden", function()
		local arrive = late(true)
		local drawing = still()
		local card = Instance.new("Frame")
		card.Visible = false
		card.Parent = screen
		assert(drawing.Parent, "it is nowhere").Parent = card
		arrive()
		waitsForNothing()
		expect(#shown(drawing, "Brow")).toBe(0)
		card.Visible = true
		if waitsHalf() then
			expect(#shown(drawing, "Brow")).toBe(0)
		end
		expect(opens(drawing)).toBe(true)
	end)

	it("does not show alone when the body never comes", function()
		local arrive = late(false)
		local drawing = still()
		arrive()
		waitsForNothing()
		expect(#shown(drawing, "Brow")).toBe(0)
	end)
end)

-- Boots the client again with `creature`, whose eyes are those of `face` and whose parts `make` makes.
local function reboot(creature: typeof(FakeSleeper), face: any, make: any)
	ClientHarness.destroy(harness)
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = creature }
	harness.faces = { meadow_common = face }
	harness.createMeshPart = make
	ctx = ClientHarness.boot(harness)
	task.wait()
end

describe("The face of a still drawing that changes or shows no eye", function()
	it("has one face once the mesh of its mutation comes, and in its colours", function()
		local isHeld = true
		reboot(FakeMutant, CreatureFaces.meadow_common, function(meshId: string): BasePart
			while isHeld and string.find(meshId, "Golden", 1, true) do
				task.wait()
			end
			local part = Instance.new("Part")
			part:SetAttribute("Mesh", meshId)
			return part
		end)
		-- Another one goes first: the face of this one is put after the drawing was built.
		still()
		local drawing = still("Golden")
		expect(drawing:FindFirstChild("Face")).toBeNil()
		Stage.waitFor(function(): boolean
			return drawing:FindFirstChild("Face") ~= nil
		end)
		local first = drawing:FindFirstChild("Face")
		isHeld = false
		Stage.waitFor(function(): boolean
			harness.frame:Fire(FRAME)
			return drawing:FindFirstChild("Face") ~= first
		end)
		-- For a second face, which must not come.
		Stage.pass(10)
		local count = 0
		for _, child in drawing:GetChildren() do
			count += if child.Name == "Face" then 1 else 0
		end
		expect(first).never.toBeNil()
		expect(drawing:FindFirstChild("Face")).never.toBe(first)
		expect(count).toBe(1)
		local gold = CreatureFaces.meadow_common.Tints.Golden.Brow
		expect(shown(drawing, "Brow")[1].Color).toBe(gold)
	end)

	it("has none when no eye shows asleep", function()
		reboot(FakeSleeper, CreatureFaces.canyon_common, nil)
		expect(still():FindFirstChild("Face")).toBeNil()
	end)
end)
