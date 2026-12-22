--!strict
-- Tests for BeastView by the state of a beast: a loose one, who may catch it and how far it is,
-- and what happens to the drawing of a beast that leaves the world.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Another player of the server.
local OTHER = 8000000002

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

-- A beast's model as the server builds it, `offset` studs from the local character, with the
-- attributes `attributes` on top of the harness's.
local function beastOf(
	target: ClientHarness.Harness,
	state: string,
	offset: Vector3,
	attributes: { [string]: unknown }
): Model
	local model = ClientHarness.beast(target, state, offset)
	for name, value in attributes do
		model:SetAttribute(name, value)
	end
	return model
end

-- The drawing of `model` in the folder BeastViews, if there is one.
local function drawingOf(target: ClientHarness.Harness, model: Model): Model?
	local views = target.viewRoot:FindFirstChild("BeastViews")
	local drawing = views and views:FindFirstChild(model.Name)
	return if drawing and drawing:IsA("Model") then drawing else nil
end

local function bodyOf(model: Model): BasePart
	return assert(model.PrimaryPart, "expected the beast's body")
end

-- An awake loose beast, its body and its drawing, once the drawing stands on the body.
local function runner(): (BasePart, Model)
	local model = beastOf(harness, "Loose", Vector3.new(20, 0, 0), { Awake = true })
	ClientHarness.check(harness)
	return bodyOf(model), assert(drawingOf(harness, model), "expected the loose beast drawn")
end

describe("BeastView running beasts", function()
	it("glides between two places of the server instead of jumping", function()
		local body, drawing = runner()
		local frames = math.round(MovementConfig.CheckSeconds * 60)
		local step = 2
		local longest, last = 0, drawing:GetPivot().Position
		for _ = 1, 10 do
			body.CFrame += Vector3.new(0, 0, step)
			for _ = 1, frames do
				harness.frame:Fire(1 / 60)
				local at = drawing:GetPivot().Position
				longest, last = math.max(longest, (at - last).Magnitude), at
			end
		end

		expect(longest <= step / frames + 0.05).toBe(true)
		expect((last - body.Position).Magnitude < step).toBe(true)
	end)

	it("does not pause while the server's places come a little early or late", function()
		local body, drawing = runner()
		local shortest = math.huge
		for index, frames in { 12, 14, 11, 14, 12, 14, 11, 14 } do
			body.CFrame += Vector3.new(0, 0, 2)
			for _ = 1, frames do
				local from = drawing:GetPivot().Position
				harness.frame:Fire(1 / 60)
				if index > 1 then
					local moved = (drawing:GetPivot().Position - from).Magnitude
					shortest = math.min(shortest, moved)
				end
			end
		end

		expect(shortest > 0.08).toBe(true)
	end)
end)

describe("BeastView running beasts that stop, turn or are put elsewhere", function()
	it("reaches the place of a beast that stopped", function()
		local body, drawing = runner()
		body.CFrame += Vector3.new(0, 0, 2)
		for _ = 1, 30 do
			harness.frame:Fire(1 / 60)
		end

		expect((drawing:GetPivot().Position - body.Position).Magnitude < 0.01).toBe(true)
	end)

	it("turns little by little to where the beast runs", function()
		local body, drawing = runner()
		body.CFrame = CFrame.lookAlong(body.Position + Vector3.xAxis, Vector3.xAxis)
		harness.frame:Fire(1 / 60)
		local first = drawing:GetPivot().LookVector:Dot(Vector3.xAxis)
		expect(first > 0 and first < 0.5).toBe(true)
		for _ = 1, 30 do
			harness.frame:Fire(1 / 60)
		end

		expect(drawing:GetPivot().LookVector:Dot(Vector3.xAxis) > 0.999).toBe(true)
	end)

	it("does not slide across the map to a beast that was put down far away", function()
		local body, drawing = runner()
		body.CFrame += Vector3.new(0, 0, 60)
		harness.frame:Fire(1 / 60)

		expect((drawing:GetPivot().Position - body.Position).Magnitude < 0.01).toBe(true)
	end)
end)

describe("BeastView loose beasts", function()
	it("does not offer a loose beast to the player who lost it", function()
		local model = beastOf(harness, "Loose", Vector3.new(3, 0, 0), { LostBy = ctx.deps.userId })
		ClientHarness.check(harness)
		expect(ctx.BeastView.nearestCapturable()).toBeNil()

		model:SetAttribute("LostBy", OTHER)
		expect(ctx.BeastView.nearestCapturable()).toBe(model.Name)
	end)

	it("measures reach on the ground, as the server does", function()
		-- 8 studs away on the ground and 3 lower: 8.5 studs in a straight line.
		local model = beastOf(harness, "Sleeping", Vector3.new(8, -3, 0), {})
		ClientHarness.check(harness)

		expect(ctx.BeastView.nearestCapturable()).toBe(model.Name)
	end)

	it("drops the drawing of a Penned or Gone beast", function()
		local penned = beastOf(harness, "Sleeping", Vector3.new(10, 0, 0), {})
		local gone = beastOf(harness, "Loose", Vector3.new(-10, 0, 0), {})
		ClientHarness.check(harness)
		expect(drawingOf(harness, penned)).never.toBeNil()

		penned:SetAttribute("State", "Penned")
		gone:SetAttribute("State", "Gone")
		ClientHarness.check(harness)

		expect(drawingOf(harness, penned)).toBeNil()
		expect(drawingOf(harness, gone)).toBeNil()
	end)
end)
