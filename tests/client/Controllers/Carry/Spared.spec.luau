--!strict
-- Tests for what Carry leaves out of a frame: the parts of a creature that do not show, and the calm beasts
-- of others that are far from the camera, which move in one of every two frames.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local ROOM = Vector3.new(4, 5, 4)
local FRAME = 1 / 60
-- Every part of FakeSleeper is within this of its pivot, in any clip.
local WHOLE = 2.5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.creatures = { meadow_common = FakeSleeper }
	ctx = ClientHarness.boot(harness)
	task.wait()
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- How far from its pivot is the part of `drawing` that shows farthest from it, and how many show.
local function loosest(drawing: Model): (number, number)
	local most, shown = 0, 0
	for _, part in drawing:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			most = math.max(most, (part.Position - drawing:GetPivot().Position).Magnitude)
			shown += 1
		end
	end
	return most, shown
end

describe("Carry drawing of a creature", function()
	it("moves its root and what shows of it alone", function()
		CarrySteps.cartWith(harness, ROOM, 1.5)
		local drawing = CarrySteps.heldAs(harness, "meadow_common", nil, true)
		harness.frame:Fire(FRAME)
		local _, shown = loosest(drawing)
		local before: { [BasePart]: CFrame } = {}
		for _, part in drawing:GetChildren() do
			if part:IsA("BasePart") then
				before[part] = part.CFrame
			end
		end

		ctx.BeastView.placeDrawings({ drawing }, { drawing:GetPivot() + Vector3.new(9, 0, 0) })

		local moved = 0
		for part, place in before do
			moved += if part.CFrame ~= place then 1 else 0
		end
		expect(moved).toBe(shown + 1)
		expect((loosest(drawing))).toBeLessThan(WHOLE)
	end)

	it(
		"is whole in every frame of a cart that goes far and comes back, asleep and awake",
		function()
			local body = CarrySteps.cartWith(harness, ROOM, 1.5)
			local drawing, model = CarrySteps.heldAs(harness, "meadow_common", nil, true)
			harness.frame:Fire(FRAME)
			local wasFar, wasNear = false, false
			for index = 1, 400 do
				if index % 37 == 0 then
					model:SetAttribute("Mood", if index % 2 == 0 then "Asleep" else "Awake")
					task.wait()
				end
				-- So fast that a part a frame late would be out of its beast.
				body.CFrame *= CFrame.new(4, 0, 0) * CFrame.Angles(0, 0.05, 0)
				harness.frame:Fire(FRAME)
				local most, shown = loosest(drawing)
				expect(shown).toBeGreaterThan(0)
				expect(most).toBeLessThan(WHOLE)
				local far = drawing:FindFirstChild("FarSleep") :: BasePart
				local stand = drawing:FindFirstChild("FarStand") :: BasePart
				local isFar = far.Transparency < 1 or stand.Transparency < 1
				wasFar, wasNear = wasFar or isFar, wasNear or not isFar
			end
			expect(wasFar and wasNear).toBe(true)
		end
	)
end)

-- In how many of 20 frames the drawing moves while the cart whose body is `body` does in all of them.
local function movesIn(drawing: Model, body: BasePart): number
	local moves = 0
	for _ = 1, 20 do
		local before = drawing:GetPivot()
		body.CFrame *= CFrame.new(0.5, 0, 0)
		harness.frame:Fire(FRAME)
		moves += if drawing:GetPivot() ~= before then 1 else 0
	end
	return moves
end

-- A cart of the carrier, farther from the camera than what moves in every frame.
local function farCart(): BasePart
	local body = CarrySteps.cartWith(harness, ROOM, 1.5)
	body.CFrame += Vector3.new(BeastLook.CarryEveryFrameStuds + 40, 0, 0)
	return body
end

describe("Carry drawing far from the camera", function()
	it("moves a calm one of another player in one of every two frames", function()
		local body = farCart()
		local drawing = CarrySteps.heldAs(harness, "swamp_epic", nil, true)

		expect(movesIn(drawing, body)).toBe(10)
	end)

	it("moves one that sleeps badly in every frame, and one that is near", function()
		local body = farCart()
		local drawing, model = CarrySteps.heldAs(harness, "swamp_epic", nil, true)
		for _, mood in { "Restless", "Awake" } do
			model:SetAttribute("Mood", mood)
			task.wait()
			expect(movesIn(drawing, body)).toBe(20)
		end

		model:SetAttribute("Mood", "Asleep")
		task.wait()
		body.CFrame = CFrame.new(harness.here)
		harness.frame:Fire(FRAME)
		harness.frame:Fire(FRAME)
		expect(movesIn(drawing, body)).toBe(20)
	end)
end)

describe("Carry drawing far from the camera that does not wait", function()
	it("has one that goes to the arms there in the next frame, whichever it is", function()
		for frames = 1, 2 do
			farCart()
			local drawing, model = CarrySteps.heldAs(harness, "swamp_epic", nil, true)
			for _ = 1, frames do
				harness.frame:Fire(FRAME)
			end
			model:SetAttribute("CartSlot", nil)
			task.wait()
			harness.frame:Fire(FRAME)

			local root = assert(harness.roots[CarrySteps.carrier], "nobody carries it")
			CarrySteps.expectAtChest(drawing, root)
			model:Destroy()
			ClientHarness.check(harness)
		end
	end)

	it("moves the player's own in every frame", function()
		local body = farCart()
		local cart = assert(body.Parent, "the cart has no model")
		cart:SetAttribute("OwnerUserId", harness.userId)
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
		model:SetAttribute("Species", "swamp_epic")
		model:SetAttribute("Carrier", harness.userId)
		model:SetAttribute("CartSlot", 1)
		ClientHarness.character(harness, harness.userId, harness.here)
		ClientHarness.check(harness)
		local drawing = assert(harness.viewRoot:FindFirstChild(model.Name, true), "not drawn")

		expect(movesIn(drawing :: Model, body)).toBe(20)
	end)
end)
