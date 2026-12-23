--!strict
-- Tests for Effects in `Low` (decision D98): no particle, no glow and no flash, in a tantrum either;
-- what is a piece still shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.Controllers.Effects.EffectSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local RARE = "meadow_rare"
-- Another player of the server.
local OTHER = 8000000002

beforeEach(function()
	jest.resetModules()
end)

afterEach(Steps.destroy)

describe("Effects in Low", function()
	for _, case in Steps.CASES do
		it(`shows no particles and no glow in Low: {case.name}`, function()
			Steps.boot("Low")
			Steps.join()
			case.play()

			expect(Steps.shown("ParticleEmitter")).toEqual({})
			expect(Steps.shown("GuiObject")).toEqual({})
			for _, item in Steps.shown("BasePart") do
				expect((item :: BasePart).Material == Enum.Material.Neon).toBe(false)
			end
			expect(#Steps.playing(case.name)).toBe(if Steps.KEPT[case.name] then 1 else 0)
		end)
	end

	it("shows no particles in a tantrum in Low", function()
		local harness = Steps.boot("Low")
		Steps.join()
		ClientHarness.character(harness, OTHER, harness.here + Vector3.new(0, 0, 30))
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(20, 0, 0))
		model:SetAttribute("Carrier", OTHER)
		ClientHarness.check(harness)
		model:SetAttribute("Carrier", nil)
		model:SetAttribute("State", "Loose")
		model:SetAttribute("Awake", true)
		task.wait()
		Steps.frame()

		expect(Steps.shown("ParticleEmitter")).toEqual({})
	end)
end)

describe("Effects when the detail changes", function()
	it("puts out what plays when Low comes", function()
		local _, ctx = Steps.boot()
		Steps.join()
		Steps.deliver(RARE, 5)
		Steps.send({ rebirths = 3 })
		Steps.frame()

		ctx.Effects.setDetail("Low")
		Steps.frame()

		expect(Steps.shown("ParticleEmitter")).toEqual({})
		expect(Steps.shown("GuiObject")).toEqual({})
		for _, item in Steps.shown("BasePart") do
			expect((item :: BasePart).Material == Enum.Material.Neon).toBe(false)
		end
	end)

	it("puts out a tantrum that is playing when Low comes, and not only the next ones", function()
		local harness, ctx = Steps.boot()
		Steps.join()
		ClientHarness.character(harness, OTHER, harness.here + Vector3.new(0, 0, 30))
		local model = ClientHarness.beast(harness, "Carried", Vector3.new(20, 0, 0))
		model:SetAttribute("Carrier", OTHER)
		ClientHarness.check(harness)
		model:SetAttribute("Carrier", nil)
		model:SetAttribute("State", "Loose")
		model:SetAttribute("Awake", true)
		task.wait()
		Steps.frame()
		expect(#Steps.shown("ParticleEmitter") > 0).toBe(true)

		ctx.Effects.setDetail("Low")
		Steps.frame()

		expect(Steps.shown("ParticleEmitter")).toEqual({})
	end)

	it("shows everything again in High", function()
		local _, ctx = Steps.boot("Low")
		Steps.join()
		ctx.Effects.setDetail("High")
		Steps.capture(Vector3.new(6, -2, 0))

		expect(#Steps.shown("ParticleEmitter") > 0).toBe(true)
	end)
end)
