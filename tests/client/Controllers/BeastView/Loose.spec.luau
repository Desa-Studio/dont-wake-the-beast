--!strict
-- Tests for BeastView by the state of a beast: a loose one, who may catch it and how far it is,
-- and what happens to the drawing of a beast that leaves the world.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

describe("BeastView loose beasts", function()
	it("moves the drawing of an awake loose beast every frame", function()
		local model = beastOf(harness, "Loose", Vector3.new(20, 0, 0), { Awake = true })
		ClientHarness.check(harness)

		bodyOf(model).Position += Vector3.new(0, 0, 5)
		harness.frame:Fire(1 / 60)

		local drawing = assert(drawingOf(harness, model), "expected the loose beast drawn")
		expect((drawing:GetPivot().Position - bodyOf(model).Position).Magnitude < 0.01).toBe(true)
	end)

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
