--!strict
-- Tests for the contracts of the sprint 5 controllers (R001-T059): CartControls, BiomeControls,
-- CartView and WildBeastView boot with the others, the first two asking the server, and Carry tells
-- the player of a capture in a locked biome. What each controller does is tested by the tasks that fill them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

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

describe("Sprint 5 controllers", function()
	it("boots the four new controllers, the cart and the biomes asking", function()
		local cart, biomes = ctx.CartControls, ctx.BiomeControls
		expect(cart.name).toBe("CartControls")
		expect(biomes.name).toBe("BiomeControls")
		expect(ctx.CartView.name).toBe("CartView")
		expect(ctx.WildBeastView.name).toBe("WildBeastView")

		expect(cart.view()).toBeNil()
		expect(cart.cageAt(0)).toBeNil()
		expect(biomes.owned()).toEqual({ "Meadow" })
		expect(biomes.isOpen("Meadow")).toBe(true)
		expect(biomes.isOpen("Swamp")).toBe(false)
		expect(biomes.legendary()).toBeNil()
		cart.takeOut()
		harness.clock:advance(1)
		cart.park()
		harness.clock:advance(1)
		cart.repair()
		biomes.buy("Swamp")
		expect(ClientHarness.sentNames(harness)).toEqual({
			"CartTakeOut",
			"CartPark",
			"CartRepair",
			"BuyBiome",
		})
		local signals = {
			cart.Changed,
			cart.Refused,
			biomes.Changed,
			biomes.LegendaryChanged,
			biomes.Refused,
		} :: { any }
		for _, signal in signals do
			expect(type(signal.Connect)).toBe("function")
		end
	end)
end)

describe("Carry in a locked biome", function()
	it("tells the player when the server refuses a capture with locked", function()
		local refused: { string } = {}
		ctx.Carry.CaptureRefused:Connect(function(code: string)
			table.insert(refused, code)
		end)
		ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
		harness.answers.CaptureStart = function()
			return { ok = false, code = "locked" }
		end
		ClientHarness.check(harness)

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds)

		expect(refused).toEqual({ "locked" })
	end)
end)
