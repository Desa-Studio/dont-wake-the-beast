--!strict
-- Tests for Gleams, Trails and Auras: a mutated beast gleams from near while it sleeps, bursts in its color
-- when somebody gets it, leaves a trail on the way and shines in its pen (spec 007, J4).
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
local GLEAM, TRAIL = "Gleam", "MutantTrail"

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

describe("Gleams", function()
	it("come out of a mutated beast that sleeps near, and of no other", function()
		local golden = sleeper(Vector3.new(20, 0, 0), "Golden")
		sleeper(Vector3.new(30, 0, 0))
		sleeper(Vector3.new(WonderLooks.GleamStuds + 20, 0, 0), "Golden")
		Steps.look(harness)

		local lit = Steps.lit(harness, GLEAM)
		expect(#lit).toBe(1)
		local body = golden.PrimaryPart :: BasePart
		expect(Steps.apart(lit[1].Position, body.Position) < 0.1).toBe(true)
	end)

	it("start when a star changes the beast in front of the player", function()
		local model = sleeper(Vector3.new(20, 0, 0))
		Steps.look(harness)
		expect(Steps.lit(harness, GLEAM)).toEqual({})

		model:SetAttribute("Mutation", "Crystal")
		Steps.look(harness)
		expect(#Steps.lit(harness, GLEAM)).toBe(1)
	end)

	it("are never more than MaxGleams, nor made twice", function()
		local models: { Model } = {}
		for index = 1, WonderLooks.MaxGleams + 3 do
			table.insert(models, sleeper(Vector3.new(4 * index, 0, 0), "Golden"))
		end
		Steps.look(harness)
		expect(#Steps.lit(harness, GLEAM)).toBe(WonderLooks.MaxGleams)
		local made = Steps.made(harness, "ParticleEmitter")

		models[1]:Destroy()
		Steps.look(harness)
		expect(#Steps.lit(harness, GLEAM)).toBe(WonderLooks.MaxGleams)
		expect(Steps.made(harness, "ParticleEmitter")).toBe(made)
	end)

	it("do not show in Low", function()
		sleeper(Vector3.new(20, 0, 0), "Golden")
		Steps.look(harness)
		ctx.Effects.setDetail("Low")
		Steps.look(harness)
		expect(Steps.lit(harness, GLEAM)).toEqual({})
	end)
end)

describe("Effects for who asked Roblox for less motion", function()
	it("shows no specks, from the moment they ask", function()
		sleeper(Vector3.new(20, 0, 0), "Golden")
		Steps.look(harness)
		expect(#Steps.lit(harness, GLEAM)).toBe(1)

		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		Steps.look(harness)
		expect(Steps.lit(harness, GLEAM)).toEqual({})
	end)
end)

describe("Effects.burst", function()
	it("plays where somebody took a mutated beast, in its color", function()
		local model = sleeper(Vector3.new(20, 0, 0), "Shadow")
		Steps.look(harness)
		local place = (model.PrimaryPart :: BasePart).Position
		take(model)

		local lit = Steps.lit(harness, "ShadowBurst")
		expect(#lit).toBe(1)
		expect(Steps.apart(lit[1].Position, place) < 0.1).toBe(true)
		expect(Steps.lit(harness, GLEAM)).toEqual({})
	end)

	it("is there for who celebrates it, and says nothing for no mutation", function()
		ctx.Effects.burst("Crystal", CFrame.new(harness.here))
		expect(#Steps.lit(harness, "CrystalBurst")).toBe(1)
		ctx.Effects.burst("Plaid", CFrame.new(harness.here))
	end)
end)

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
