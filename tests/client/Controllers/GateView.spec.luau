--!strict
-- Tests for GateView: the gate of a biome goes away on the client of whoever opened it, and only
-- there (decision D78).
local CollectionService = game:GetService("CollectionService")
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

-- More than GateView waits between two looks at the gates; about half of what a gate takes to go,
-- and more than all of it.
local LOOK = 0.3
local HALF = 0.8
local GONE = 2
local OPEN_SWAMP = { "Meadow", "Swamp" }
-- How much of the light of a closed gate is taken away, so that two in a row do not burn to white.
local CLOSED = 0.7

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

-- The gate of `biome` where the server builds it, in the world of the harness.
local function buildGate(biome: string): BasePart
	local world = harness.viewRoot:FindFirstChild("World") or Instance.new("Model")
	world.Name = "World"
	local strip = Instance.new("Model")
	strip.Name = biome
	local gate = Instance.new("Part")
	gate.Name = "Gate"
	gate.Transparency = 0.5
	gate.Parent = strip
	strip.Parent = world
	world.Parent = harness.viewRoot
	return gate
end

local function pushBiomes(biomes: { string })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { biomes = biomes }, cleared = {} })
end

local function pass(seconds: number)
	harness.frame:Fire(seconds)
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("GateView", function()
	it("hides the gate of an open biome and leaves a closed one", function()
		local swamp, canyon = buildGate("Swamp"), buildGate("Canyon")

		pushBiomes(OPEN_SWAMP)
		pass(LOOK)

		expect(swamp.LocalTransparencyModifier).toBe(1)
		expect(canyon.LocalTransparencyModifier).toBeCloseTo(CLOSED, 4)
		-- What the server shows to everybody else does not change.
		expect(swamp.Transparency).toBe(0.5)
	end)

	it("hides a gate that streams in after its biome was opened", function()
		pushBiomes(OPEN_SWAMP)
		pass(LOOK)

		local late = buildGate("Swamp")
		pass(LOOK)

		expect(late.LocalTransparencyModifier).toBe(1)
	end)
end)

describe("GateView after a purchase", function()
	it("waits for the panel to close and then takes the gate away little by little", function()
		local gate = buildGate("Swamp")
		pass(LOOK)
		ctx.PanelControls.open("Biomes")
		ctx.BiomeControls.buy("Swamp")
		pushBiomes(OPEN_SWAMP)

		pass(GONE)
		local behindPanel = gate.LocalTransparencyModifier
		ctx.PanelControls.close()
		pass(HALF)
		local going = gate.LocalTransparencyModifier
		pass(GONE)

		expect(behindPanel).toBeCloseTo(CLOSED, 4)
		expect(going > CLOSED and going < 1).toBe(true)
		expect(gate.LocalTransparencyModifier).toBe(1)
	end)
end)

describe("GateView in Low", function()
	it("says goodbye without glow or sparks", function()
		buildGate("Swamp")
		pass(LOOK)
		local light = harness.viewRoot:FindFirstChild("GateCurtain")
		assert(light and light:IsA("BasePart"), "expected the light of the goodbye")
		local sparks = light:FindFirstChildOfClass("ParticleEmitter")
		assert(sparks, "expected the sparks of the goodbye")
		ctx.GateView.setDetail("Low")

		ctx.BiomeControls.buy("Swamp")
		pushBiomes(OPEN_SWAMP)
		pass(HALF)

		-- The gate still goes behind a plain light.
		expect(light.Transparency < 1).toBe(true)
		expect(light.Material).toBe(Enum.Material.SmoothPlastic)
		expect(sparks.Parent).toBeNil()
		ctx.GateView.setDetail("High")
		expect(light.Material).toBe(Enum.Material.Neon)
		expect(sparks.Parent).toBe(light)
	end)

	it("starts plain when the settings said so before it did", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.savedQuality = 1
		ctx = ClientHarness.boot(harness)

		local light = harness.viewRoot:FindFirstChild("GateCurtain")
		assert(light and light:IsA("BasePart"), "expected the light of the goodbye")
		expect(light.Material).toBe(Enum.Material.SmoothPlastic)
	end)
end)

describe("GateView beside BiomeView", function()
	it("is the only one that writes on a gate, open or closed, as its biome is dressed", function()
		local swamp, canyon = buildGate("Swamp"), buildGate("Canyon")
		pushBiomes(OPEN_SWAMP)
		pass(LOOK)

		for _, gate in { swamp, canyon } do
			local strip = assert(gate.Parent, "expected the gate in its biome")
			CollectionService:AddTag(strip, "Biome")
			strip:SetAttribute("Built", #strip:GetChildren())
		end
		task.wait()
		pass(1 / 60)
		local views = assert(harness.viewRoot:FindFirstChild("BiomeViews"), "expected BiomeView")
		expect(views:FindFirstChild("Swamp")).never.toBeNil()
		expect(swamp.LocalTransparencyModifier).toBe(1)
		expect(canyon.LocalTransparencyModifier).toBeCloseTo(CLOSED, 4)

		pass(LOOK)

		expect(swamp.LocalTransparencyModifier).toBe(1)
		expect(canyon.LocalTransparencyModifier).toBeCloseTo(CLOSED, 4)
	end)
end)
