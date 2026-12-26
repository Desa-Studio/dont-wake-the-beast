--!strict
-- Tests for how a beast that turns Golden near the player as a Golden Hour begins is seen (spec 012, AS): with a burst.
-- A Crystal and a Shadow have their own, as any that comes, and so has what a star makes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local HourSteps = require(ReplicatedStorage.Tests.client.GoldenHourSteps)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- The mutation and the place of every burst.
local bursts: { { mutation: string, at: Vector3 } }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	bursts = {}
	jest.spyOn(ctx.Effects, "burst").mockImplementation(function(mutation: string, at: CFrame)
		table.insert(bursts, { mutation = mutation, at = at.Position })
	end)
end)

afterEach(function()
	jest.restoreAllMocks()
	ClientHarness.destroy(harness)
end)

-- A beast that sleeps near, seen for a while in the hour, or a minute before it.
local function sleeper(at: number): Model
	HourSteps.switch(harness, true)
	HourSteps.goTo(harness, at)
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, -20))
	task.wait()
	HourSteps.run(harness, 1)
	expect(#ctx.BeastView.sleepingNear(50)).toBe(1)
	return model
end

local function turn(model: Model, mutation: string)
	model:SetAttribute("Mutation", mutation)
	HourSteps.run(harness, 1)
end

describe("A beast that turns Golden in the Golden Hour", function()
	it("bursts where it sleeps, once", function()
		local model = sleeper(10)
		turn(model, "Golden")
		HourSteps.run(harness, 2)
		expect(#bursts).toBe(1)
		expect(bursts[1].mutation).toBe("Golden")
		local body = assert(model.PrimaryPart, "expected its body")
		expect(((bursts[1].at - body.Position) * Vector3.new(1, 0, 1)).Magnitude).toBeCloseTo(0)
	end)

	it("does not when it was Golden as it came into sight", function()
		local model = sleeper(10)
		model:Destroy()
		local golden = ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, -25))
		golden:SetAttribute("Mutation", "Golden")
		task.wait()
		HourSteps.run(harness, 1)
		expect(#bursts).toBe(0)
	end)
end)

describe("A beast that turns Golden in a Golden Moon", function()
	it("bursts too, and not as it turns back", function()
		local index = math.ceil(harness.clock:now() / 300)
		while NightRules.kindOf(index) ~= "Golden" do
			index += 1
		end
		ClientHarness.advance(harness, index * 300 + 5 - harness.clock:now())
		local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(0, 0, -20))
		task.wait()
		HourSteps.run(harness, 1)
		turn(model, "Golden")
		expect(#bursts).toBe(1)
		model:SetAttribute("Mutation", nil)
		HourSteps.run(harness, 1)
		expect(#bursts).toBe(1)
	end)
end)

describe("Any other beast that changes", function()
	it("does not burst here: a Crystal, a Shadow nor one out of the hour", function()
		local model = sleeper(10)
		turn(model, "Crystal")
		-- After it, in a night without a Golden Moon.
		local after = GoldenHourRules.spanOf(harness.clock:now()) + 3700
		while NightRules.moonOf(after) do
			after += 300
		end
		ClientHarness.advance(harness, after - harness.clock:now())
		model:SetAttribute("Mutation", nil)
		HourSteps.run(harness, 1)
		turn(model, "Golden")
		expect(#bursts).toBe(0)
	end)

	it("does not burst here when it is a star that made it", function()
		local model = sleeper(10)
		Steps.push(harness, {
			star = {
				id = model:GetAttribute("BeastId"),
				species = model:GetAttribute("Species"),
				biome = "Meadow",
				x = 0,
				z = -20,
				at = harness.clock:now(),
			},
		})
		turn(model, "Golden")
		expect(#bursts).toBe(0)
	end)
end)
