--!strict
-- Tests for what a peer asks BeastView of its drawings: the clip they play and how much of them
-- shows (Types/Creature.Detail).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastViewModule = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView
local FRAME = 1 / 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeCreature, meadow_uncommon = FakeSleeper }
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- A drawing of a fake creature that plays `clip`, `studs` from the camera.
local function playing(clip: string, studs: number): Model
	local spec = { name = "asked", species = "meadow_common", clip = clip }
	local drawing = ctx.BeastView.buildDrawing(spec)
	drawing:PivotTo(CFrame.new(harness.here + Vector3.new(0, 0, -studs)))
	drawing.Parent = harness.viewRoot
	return drawing
end

local function clipOf(drawing: Model): string?
	return require(BeastViewModule.CreatureDrawings).clipOf(drawing)
end

local function head(drawing: Model): BasePart
	return assert(drawing:FindFirstChild("Head"), "no head") :: BasePart
end

-- How many of `drawings` nod in half a second. The camera may have just changed level.
local function moving(drawings: { Model }): number
	harness.frame:Fire(FRAME)
	local looks = {}
	for index, drawing in drawings do
		looks[index] = head(drawing).CFrame.LookVector
	end
	harness.frame:Fire(0.5)
	local count = 0
	for index, drawing in drawings do
		count += if head(drawing).CFrame.LookVector:FuzzyEq(looks[index], 1e-3) then 0 else 1
	end
	return count
end

-- How many of `drawings` show their snore bubble.
local function snoring(drawings: { Model }): number
	local count = 0
	for _, drawing in drawings do
		local bubble = drawing:FindFirstChild("Bubble") :: BasePart
		count += if bubble.Transparency == CreatureView.BubbleThrough then 1 else 0
	end
	return count
end

describe("BeastView clips a peer asks for", function()
	it("plays the clip it is asked for", function()
		local drawing = playing("Idle", 10)
		expect(clipOf(drawing)).toBe("Idle")
		expect((drawing:FindFirstChild("Eyes") :: BasePart).Transparency).toBe(0)

		ctx.BeastView.playDrawing(drawing, "Walk")
		expect(clipOf(drawing)).toBe("Walk")
	end)

	it("shows the pieces of a sleeper that is awake from the start", function()
		local spec = { name = "asked", species = "meadow_uncommon", clip = "Idle" }
		local drawing = ctx.BeastView.buildDrawing(spec)
		expect((drawing:FindFirstChild("SleepBody") :: BasePart).Transparency).toBe(1)
		expect((drawing:FindFirstChild("Body") :: BasePart).Transparency).toBe(0)
	end)

	it("leaves still a drawing without a clip, whatever it is told", function()
		local still = ctx.BeastView.buildDrawing({ name = "still", species = "meadow_common" })
		ctx.BeastView.playDrawing(still, "Run")
		expect(clipOf(still)).toBeNil()
	end)

	it("stops animating a drawing that is destroyed", function()
		local drawing = playing("Idle", 10)
		drawing:Destroy()
		task.wait()
		expect(clipOf(drawing)).toBeNil()
		harness.frame:Fire(FRAME)
	end)
end)

describe("BeastView box", function()
	it("is that of the beast, whether its snore bubble shows or not", function()
		local drawing = playing("Sleep", 80)
		local bubble = drawing:FindFirstChild("Bubble") :: BasePart
		harness.frame:Fire(FRAME)
		bubble.Transparency = 1
		local without = ctx.BeastView.boxOf(drawing)
		bubble.Transparency, bubble.Size = CreatureView.BubbleThrough, Vector3.one * 9
		expect(ctx.BeastView.boxOf(drawing)).toEqual(without)
	end)
end)

describe("BeastView detail", function()
	it("animates only the 12 nearest in Low", function()
		local drawings = {}
		for index = 1, 20 do
			drawings[index] = playing("Sleep", index)
		end
		expect(moving(drawings)).toBe(20)
		expect(snoring(drawings)).toBe(20)
		ctx.BeastView.setDetail("Low")
		expect(moving(drawings)).toBe(12)
		-- The ones that stopped do not keep a bubble frozen on the snout.
		expect(snoring(drawings)).toBe(12)
		expect(moving(table.move(drawings, 1, 12, 1, {}))).toBe(12)
	end)

	it("goes back to 40 in High", function()
		local drawings = {}
		for index = 1, 45 do
			drawings[index] = playing("Sleep", index / 2)
		end
		ctx.BeastView.setDetail("Low")
		expect(moving(drawings)).toBe(12)
		ctx.BeastView.setDetail("High")
		expect(moving(drawings)).toBe(40)
	end)

	it("shows the far mesh from 30 studs on in Low", function()
		local drawing = playing("Sleep", 45)
		local far = drawing:FindFirstChild("FarSleep") :: BasePart
		harness.frame:Fire(FRAME)
		expect(far.Transparency).toBe(1)
		ctx.BeastView.setDetail("Low")
		harness.frame:Fire(FRAME)
		expect(far.Transparency).toBe(0)
		ctx.BeastView.setDetail("High")
		harness.frame:Fire(FRAME)
		expect(far.Transparency).toBe(1)
	end)
end)

-- The colors of the parts of `drawings` that are neon, by drawing and part.
local function neon(drawings: { Model }): { [string]: Color3 }
	local colors = {}
	for index, drawing in drawings do
		for place, part in drawing:GetChildren() do
			if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
				colors[`{index}/{place}/{part.Name}`] = part.Color
			end
		end
	end
	return colors
end

describe("BeastView glow", function()
	it("takes the glow off the bright parts in Low and gives it back", function()
		local blocks = ctx.BeastView.buildDrawing({ name = "blocks", species = "swamp_epic" })
		local drawings = { playing("Idle", 10), blocks }
		local bright = neon(drawings)
		expect((next(neon({ drawings[1] })))).never.toBeNil()
		expect((next(neon({ blocks })))).never.toBeNil()

		ctx.BeastView.setDetail("Low")
		expect(neon(drawings)).toEqual({})
		local late = ctx.BeastView.buildDrawing({ name = "late", species = "swamp_epic" })
		expect(neon({ late })).toEqual({})
		for key, color in bright do
			local index, place = string.match(key, "(%d+)/(%d+)")
			local part =
				drawings[tonumber(index) :: number]:GetChildren()[tonumber(place) :: number]
			expect((part :: BasePart).Material).toBe(CreatureView.Material)
			expect((part :: BasePart).Color).toEqual(color)
		end

		ctx.BeastView.setDetail("High")
		expect(neon(drawings)).toEqual(bright)
		expect((next(neon({ late })))).never.toBeNil()
	end)
end)
