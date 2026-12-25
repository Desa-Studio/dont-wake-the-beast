--!strict
-- Tests for how a carried beast of blocks moves: its blocks go in one piece with their carrier or its cart,
-- few of them written in a frame, and none falls behind or out of its place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local ROOM = Vector3.new(4, 5, 4)
local FRAME = 1 / 60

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

-- The blocks of a look that `drawing` shows, in the order it has them: without the snore.
local function blocksOf(drawing: Model): { BasePart }
	local blocks: { BasePart } = {}
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "Bubble" then
			table.insert(blocks, part)
		end
	end
	return blocks
end

-- How far, in studs, the block of `drawing` most out of its place is from where a still drawing of
-- `species` as big has it.
local function worstOf(drawing: Model, species: string): number
	local still = ctx.BeastView.buildDrawing({ name = "Still", species = species })
	still:ScaleTo(drawing:GetScale())
	local wanted, blocks = blocksOf(still), blocksOf(drawing)
	expect(#blocks).toBe(#wanted)
	local worst = 0
	for index, block in blocks do
		local place = still:GetPivot():ToObjectSpace(wanted[index].CFrame)
		local now = drawing:GetPivot():ToObjectSpace(block.CFrame)
		-- A corner a stud off the middle tells a turn too.
		local corner = Vector3.one
		worst = math.max(worst, (now * corner - place * corner).Magnitude)
	end
	still:Destroy()
	return worst
end

-- Has the cart whose body is `body` go round for `seconds`, and calls `look` after every frame.
local function goRound(body: BasePart, seconds: number, look: () -> ())
	local start = body.CFrame
	for index = 1, math.round(seconds / FRAME) do
		local angle = index * FRAME * 2
		body.CFrame = start * CFrame.new(8 * math.sin(angle), 0, 0) * CFrame.Angles(0, angle, 0)
		harness.frame:Fire(FRAME)
		look()
	end
end

describe("Carry drawing in one piece", function()
	for _, species in { "swamp_epic", "volcano_common" } do
		it(`writes two parts of a {species}, whatever the blocks it has`, function()
			local drawing = CarrySteps.heldAs(harness, species, nil, false)
			local anchored = 0
			for _, part in drawing:GetChildren() do
				if part:IsA("BasePart") and part.Anchored and part.Name ~= "Bubble" then
					anchored += 1
				end
			end
			expect(#blocksOf(drawing)).toBeGreaterThan(5)
			expect(anchored).toBe(2)
		end)

		it(`keeps every block of a {species} in its place in a cart that goes round`, function()
			local body = CarrySteps.cartWith(harness, ROOM, 1.5)
			local drawing = CarrySteps.heldAs(harness, species, "Large", true)
			local worst = 0
			goRound(body, 2, function()
				worst = math.max(worst, worstOf(drawing, species))
			end)
			expect(worst).toBeLessThan(CarrySteps.breathStuds)
		end)

		it(`keeps them in it as a {species} goes from the cart to the arms`, function()
			CarrySteps.cartWith(harness, ROOM, 1.5)
			local drawing, model = CarrySteps.heldAs(harness, species, nil, true)
			harness.frame:Fire(FRAME)
			local before = drawing:GetScale()

			model:SetAttribute("CartSlot", nil)
			task.wait()
			harness.frame:Fire(FRAME)

			expect(drawing:GetScale()).never.toBeCloseTo(before, 2)
			expect(worstOf(drawing, species)).toBeLessThan(CarrySteps.breathStuds)
		end)
	end
end)

describe("Carry drawing of what is over the blocks", function()
	it("takes the snore along in the same frame", function()
		CarrySteps.cartWith(harness, ROOM, 1.5)
		local drawing = CarrySteps.heldAs(harness, "swamp_epic", nil, true)
		-- Almost a whole breath: the bubble is at its biggest.
		for _ = 1, math.round((CreatureView.BlockBreath.Seconds - 0.5) / FRAME) do
			harness.frame:Fire(FRAME)
		end
		local bubble = assert(drawing:FindFirstChild("Bubble"), "it does not snore") :: BasePart
		expect(bubble.Transparency).toBeLessThan(1)
		local before = drawing:GetPivot():ToObjectSpace(bubble.CFrame).Position

		-- Alone: in a whole frame BeastView may put the bubble in its place after Carry moves.
		ctx.BeastView.placeDrawings(
			{ drawing },
			{ drawing:GetPivot() * CFrame.new(3, 0, 0) * CFrame.Angles(0, 1, 0) }
		)

		local now = drawing:GetPivot():ToObjectSpace(bubble.CFrame).Position
		expect((now - before).Magnitude).toBeLessThan(0.1)
	end)

	it("takes an open eye along", function()
		local body = CarrySteps.cartWith(harness, ROOM, 1.5)
		local drawing, model = CarrySteps.heldAs(harness, "canyon_epic", nil, true)
		model:SetAttribute("Mood", "Awake")
		task.wait()
		for _ = 1, 30 do
			harness.frame:Fire(FRAME)
		end
		local eye = assert(drawing:FindFirstChild("OpenEye"), "it has no eye") :: BasePart
		local before = drawing:GetPivot():ToObjectSpace(eye.CFrame)

		goRound(body, 0.5, function()
			local now = drawing:GetPivot():ToObjectSpace(eye.CFrame)
			expect(eye.Transparency).toBe(0)
			expect((now.Position - before.Position).Magnitude).toBeLessThan(0.02)
		end)
	end)
end)
