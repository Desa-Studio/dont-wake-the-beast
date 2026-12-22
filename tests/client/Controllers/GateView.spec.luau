--!strict
-- Tests for GateView: the gate of a biome goes away on the client of whoever opened it, and only
-- there (decision D78).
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
		expect(canyon.LocalTransparencyModifier).toBe(0)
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

		expect(behindPanel).toBe(0)
		expect(going > 0 and going < 1).toBe(true)
		expect(gate.LocalTransparencyModifier).toBe(1)
	end)
end)
