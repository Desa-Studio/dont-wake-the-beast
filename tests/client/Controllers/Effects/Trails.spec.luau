--!strict
-- Tests for Trails: the trail behind a mutated beast somebody carries, and the shape of its mutation at the
-- feet of who has it in their arms (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CrownLooks = require(ReplicatedStorage.Shared.Config.CrownLooks)
local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.WonderSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local OTHER = 8000000002
local TRAIL = "MutantTrail"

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

local function sleeper(offset: Vector3, mutation: string?): Model
	local model = ClientHarness.beast(harness, "Sleeping", offset)
	model:SetAttribute("Mutation", mutation)
	return model
end

-- Somebody else takes `model` in their arms.
local function take(model: Model): BasePart
	local root = ClientHarness.character(harness, OTHER, harness.here + Vector3.new(20, 0, 0))
	model:SetAttribute("Carrier", OTHER)
	model:SetAttribute("State", "Carried")
	Steps.look(harness)
	return root
end

describe("Trails", function()
	it("follow a mutated beast in somebody's arms, and stop with it", function()
		local model = sleeper(Vector3.new(20, 0, 0), "Golden")
		Steps.look(harness)
		local root = take(model)
		expect(#Steps.lit(harness, TRAIL)).toBe(1)

		root.CFrame += Vector3.new(40, 0, 0)
		Steps.wait(harness, 1 / 60)
		local trail = Steps.lit(harness, TRAIL)[1]
		expect(Steps.apart(trail.Position, root.Position) < 6).toBe(true)

		model:SetAttribute("State", "Penned")
		Steps.look(harness)
		expect(Steps.lit(harness, TRAIL)).toEqual({})
	end)

	it("follow no beast without a mutation, and none in Low", function()
		local plain = sleeper(Vector3.new(20, 0, 0))
		take(plain)
		expect(Steps.lit(harness, TRAIL)).toEqual({})

		plain:SetAttribute("Mutation", "Golden")
		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		expect(Steps.lit(harness, TRAIL)).toEqual({})
	end)
end)

describe("The shape at the feet of who carries a mutated beast", function()
	it("goes with them, in Low too, and stops with it", function()
		local model = sleeper(Vector3.new(20, 0, 0), "Crystal")
		Steps.look(harness)
		local root = take(model)
		expect(#Steps.crowns(harness)).toBe(1)

		ctx.Effects.setDetail("Low")
		root.CFrame += Vector3.new(30, 0, 0)
		Steps.look(harness)
		local crown = Steps.crowns(harness)[1]
		expect(Steps.apart(crown.Position, root.Position) < 0.1).toBe(true)
		expect(crown.Position.Y < root.Position.Y).toBe(true)

		model:SetAttribute("State", "Penned")
		Steps.look(harness)
		expect(Steps.crowns(harness)).toEqual({})
	end)

	it("is for those near alone", function()
		take(sleeper(Vector3.new(20, 0, 0), "Shadow"))
		expect(#Steps.crowns(harness)).toBe(1)
		harness.here += Vector3.new(0, 0, CrownLooks.CarriedStuds * 2)
		Steps.look(harness)
		expect(Steps.crowns(harness)).toEqual({})
	end)

	it("is not under a cart, where there are several", function()
		local model = sleeper(Vector3.new(20, 0, 0), "Shadow")
		model:SetAttribute("CartSlot", 1)
		take(model)
		expect(Steps.crowns(harness)).toEqual({})
	end)
end)

describe("The shape at the feet of a carrier who changes", function()
	it("is not left on the ground when they have no body", function()
		take(sleeper(Vector3.new(20, 0, 0), "Golden"))
		expect(#Steps.crowns(harness)).toBe(1)
		harness.roots[OTHER] = nil
		Steps.look(harness)
		expect(Steps.crowns(harness)).toEqual({})
	end)

	it("is on the ground for any avatar, also one who comes back as another", function()
		local root = take(sleeper(Vector3.new(20, 0, 0), "Golden"))
		local character = Instance.new("Model")
		local humanoid = Instance.new("Humanoid")
		humanoid.RigType, humanoid.HipHeight = Enum.HumanoidRigType.R15, 1.5
		humanoid.Parent = character
		character.Parent = harness.serverRoot
		root.Parent = character
		local function drop(): number
			Steps.look(harness)
			return root.Position.Y - Steps.crowns(harness)[1].Position.Y
		end
		expect(drop()).toBeCloseTo(root.Size.Y / 2 + 1.5, 2)
		-- The legs of an R6 one are not in its HipHeight.
		humanoid.RigType, humanoid.HipHeight = Enum.HumanoidRigType.R6, 0
		expect(drop()).toBeCloseTo(root.Size.Y / 2 + 2, 2)
	end)

	it("shows however many go in carts", function()
		for index = 1, WonderLooks.MaxTrails do
			local model = sleeper(Vector3.new(20, 0, 5 * index), "Golden")
			model:SetAttribute("CartSlot", 1)
			take(model)
		end
		take(sleeper(Vector3.new(20, 0, 0), "Golden"))
		expect(#Steps.crowns(harness)).toBe(1)
	end)
end)
