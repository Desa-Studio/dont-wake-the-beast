--!strict
-- Tests for Births: a beast that comes to the world in front of the player grows out of the ground, or fades
-- in for who asked Roblox for less motion; one that was there already, is far or behind is just there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BirthConfig = require(ReplicatedStorage.Shared.Config.Births)
local CreatureFaces = require(ReplicatedStorage.Shared.Config.Faces)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)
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
-- Far more than a mesh takes to be seen, on a machine that is busy with something else.
local MOST_SECONDS = 10
local AHEAD = Vector3.new(0, 0, -20)
-- As the server makes it (Services/Beasts/Models).
local BODY = Vector3.new(3, 2, 4)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

-- Boots a client that looks along -Z, with the creature of the Common of Meadow.
beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	harness.toCamera = function(point: Vector3): Vector3?
		return point - harness.here
	end
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function play(seconds: number)
	for _ = 1, math.ceil(seconds / FRAME - 0.001) do
		harness.frame:Fire(FRAME)
	end
end

-- A beast that sleeps `offset` studs from the camera since `ago` seconds, and its drawing.
local function born(offset: Vector3, ago: number, species: string?): (Model, Model)
	local now = (ctx.deps.serverTime :: () -> number)()
	local model = ClientHarness.beast(harness, "Gone", offset, now - ago);
	(model.PrimaryPart :: BasePart).Size = BODY
	model:SetAttribute("Species", species or "meadow_common")
	model:SetAttribute("State", "Sleeping")
	task.wait()
	return model, assert(ctx.BeastView.drawingOf(model), "expected the beast to be drawn")
end

-- How high the ground under the body of `model` is, and the lowest side of its `drawing`.
local function feetOf(model: Model, drawing: Model): (number, number)
	local body = model.PrimaryPart :: BasePart
	return body.Position.Y - body.Size.Y / 2, CarrySteps.cornersOf(drawing).Y
end

-- The parts of `drawing` this client does not show whole.
local function faded(drawing: Model): number
	local count = 0
	for _, part in drawing:GetDescendants() do
		if part:IsA("BasePart") and part.LocalTransparencyModifier > 0 then
			count += 1
		end
	end
	return count
end

describe("A beast born in front of the player", function()
	it("starts small and is its size a moment later", function()
		local _, drawing = born(AHEAD, 0.1)
		expect(drawing:GetScale()).toBeCloseTo(BirthConfig.From, 3)
		play(BirthConfig.GrowSeconds / 3)
		local halfway = drawing:GetScale()
		expect(halfway > BirthConfig.From and halfway < 1).toBe(true)
		play(BirthConfig.GrowSeconds)
		expect(drawing:GetScale()).toBe(1)
	end)

	it("grows from the ground, and stays where the server has it", function()
		local model, drawing = born(AHEAD, 0.1)
		local ground, low = feetOf(model, drawing)
		expect(math.abs(low - ground) < 0.4).toBe(true)
		play(BirthConfig.GrowSeconds / 3)
		ground, low = feetOf(model, drawing)
		expect(math.abs(low - ground) < 0.4).toBe(true)
		-- The looks a few times a second do not put it in its place before time.
		harness.frame:Fire(0.25)
		play(BirthConfig.GrowSeconds)
		local body = model.PrimaryPart :: BasePart
		expect((drawing:GetPivot().Position - body.Position).Magnitude < 0.001).toBe(true)
	end)
end)

-- How many times the client asked for a mesh to be there.
local asked = 0

-- Boots the client again with a mesh that never comes, or comes once what it returns is called.
local function late(): () -> ()
	ClientHarness.destroy(harness)
	jest.resetModules()
	local isHere = false
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	harness.faces = CreatureFaces
	asked = 0
	harness.bringMesh = function(): boolean
		asked += 1
		while not isHere do
			task.wait()
		end
		return true
	end
	ctx = ClientHarness.boot(harness)
	task.wait()
	return function()
		isHere = true
	end
end

describe("A beast born before its mesh is there to be seen", function()
	it("waits for it as a sprout, and tells nobody meanwhile", function()
		local arrive = late()
		local told = 0
		ctx.BeastView.Sprouted:Connect(function()
			told += 1
		end)
		local _, drawing = born(AHEAD, 0.1)
		play(BirthConfig.GrowSeconds)
		expect(drawing:GetScale()).toBeCloseTo(BirthConfig.From, 3)
		expect(told).toBe(0)
		arrive()
		-- However long this machine takes to say that it is seen: the clock of the game stands still.
		Stage.waitFor(function(): boolean
			harness.frame:Fire(0)
			return told > 0
		end, MOST_SECONDS)
		play(BirthConfig.GrowSeconds + FRAME)
		expect(drawing:GetScale()).toBe(1)
		expect(told).toBe(1)
	end)

	it("does not wait for it for ever", function()
		late()
		local _, drawing = born(AHEAD, 0.1)
		play(BirthConfig.MostWaitSeconds + BirthConfig.GrowSeconds + FRAME * 2)
		expect(drawing:GetScale()).toBe(1)
	end)
end)

describe("A beast that waits for its mesh", function()
	it("shows no eyes meanwhile to who asked for less motion", function()
		late()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		local _, drawing = born(AHEAD, 0.1)
		play(0.2)
		expect(drawing:GetScale()).toBe(1)
		local face = assert(drawing:FindFirstChild("Face"), "expected its face to be there")
		for _, part in face:GetDescendants() do
			if part:IsA("BasePart") then
				expect(part.LocalTransparencyModifier).toBeGreaterThan(0.9)
			end
		end
	end)

	it("does not wait for a body too far to be drawn with it", function()
		late()
		local _, drawing = born(Vector3.new(0, 0, -(CreatureView.SwitchStuds + 20)), 0.1)
		play(BirthConfig.GrowSeconds + 0.1)
		expect(drawing:GetScale()).toBe(1)
		expect(asked).toBe(0)
	end)
end)

describe("What may happen to a beast while it grows", function()
	it("is drawn whole at once if it wakes up", function()
		local model, drawing = born(AHEAD, 0.1)
		play(BirthConfig.GrowSeconds / 3)
		model:SetAttribute("State", "Loose")
		model:SetAttribute("Awake", true)
		task.wait()
		expect(drawing:GetScale()).toBe(1)
	end)

	it("may be taken while it grows", function()
		local model = born(AHEAD, 0.1)
		play(BirthConfig.GrowSeconds / 3)
		model:SetAttribute("State", "Carried")
		task.wait()
		play(BirthConfig.GrowSeconds)
		expect(ctx.BeastView.drawingOf(model)).toBeNil()
		model:SetAttribute("State", "Sleeping")
		task.wait()
		expect((ctx.BeastView.drawingOf(model) :: Model):GetScale()).toBe(1)
	end)

	it("tells its peers once, when it starts", function()
		local told: { Model } = {}
		ctx.BeastView.Sprouted:Connect(function(model: Model)
			table.insert(told, model)
		end)
		local model = born(AHEAD, 0.1)
		play(1)
		expect(told).toEqual({ model })
	end)

	it("is a colossus from the start when it is a Legendary", function()
		local model, drawing = born(AHEAD, 0.1, "meadow_legendary")
		local ground, low = feetOf(model, drawing)
		expect(math.abs(low - ground) < 0.4).toBe(true)
		play(BirthConfig.GrowSeconds)
		expect(drawing:GetScale() > 1.5).toBe(true)
		ground, low = feetOf(model, drawing)
		expect(math.abs(low - ground) < 0.4).toBe(true)
	end)
end)

describe("A mutated beast that is born before its mesh comes", function()
	it("is whole, and as tall as one that did not grow, once it wears it", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		local isHeld = true
		harness = ClientHarness.new()
		harness.creatures = { meadow_common = FakeMutant }
		harness.createMeshPart = function(meshId: string): BasePart
			while isHeld and string.find(meshId, "Golden", 1, true) do
				task.wait()
			end
			return Instance.new("Part")
		end
		ctx = ClientHarness.boot(harness)
		task.wait()
		local dressed = 0
		ctx.BeastView.Dressed:Connect(function()
			dressed += 1
		end)
		local tops: { number } = {}
		for index, ago in { 0.1, 60 } do
			local model = ClientHarness.beast(harness, "Gone", AHEAD, harness.clock:now() - ago);
			(model.PrimaryPart :: BasePart).Size = BODY
			model:SetAttribute("Mutation", "Golden")
			model:SetAttribute("State", "Sleeping")
			task.wait()
			local drawing = assert(ctx.BeastView.drawingOf(model), "expected a drawing")
			expect(drawing:GetScale() < 1).toBe(index == 1)
		end
		isHeld = false
		local deadline = os.clock() + 2
		while dressed < 2 and os.clock() < deadline do
			task.wait()
			-- No time goes by: the first one is as small as it was born.
			harness.frame:Fire(0)
		end
		for _, near in ctx.BeastView.sleepingNear(100) do
			table.insert(tops, near.top)
		end
		expect(dressed).toBe(2)
		expect(#tops).toBe(2)
		expect(tops[1]).toBeCloseTo(tops[2], 3)
	end)
end)

describe("A beast nobody sees come", function()
	local CASES: { [string]: { offset: Vector3, ago: number } } = {
		["is there since before"] = { offset = AHEAD, ago = 60 },
		["is behind the player"] = { offset = -AHEAD, ago = 0.1 },
		["is far"] = { offset = Vector3.new(0, 0, -300), ago = 0.1 },
	}
	for name, case in CASES do
		it(`is whole from the start and tells nobody: it {name}`, function()
			local told = 0
			ctx.BeastView.Sprouted:Connect(function()
				told += 1
			end)
			local _, drawing = born(case.offset, case.ago)
			expect(drawing:GetScale()).toBe(1)
			expect(told).toBe(0)
		end)
	end
end)

describe("A beast born in front of who asked for less motion", function()
	it("fades in at its size", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		local model, drawing = born(AHEAD, 0.1)
		local place = drawing:GetPivot()
		expect(drawing:GetScale()).toBe(1)
		expect(faded(drawing) > 0).toBe(true)
		play(BirthConfig.FadeSeconds / 2)
		expect(drawing:GetPivot()).toBe(place)
		expect(faded(drawing) > 0).toBe(true)
		play(BirthConfig.FadeSeconds)
		expect(faded(drawing)).toBe(0)
		expect((model.PrimaryPart :: BasePart).LocalTransparencyModifier).toBe(1)
	end)
end)
