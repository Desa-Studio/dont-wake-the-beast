--!strict
-- Tests for Nearby: between the parked cart and the treadmill, the nearest one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PLOT = WorldLayout.plot(1)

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

-- What the player is beside `studs` to the right of the middle of the cart.
local function beside(studs: number): string?
	harness.ownPosition = Vector3.new(PLOT.cart.x + studs, 3, PLOT.cart.z)
	return require(UI.Hud.Nearby).of(ctx)
end

describe("Nearby", function()
	it("is the cart or the treadmill, the nearest one, and never both", function()
		Steps.push(harness, Steps.trip(0))
		local cartEdge = PLOT.cartSize.x / 2
		local treadmillEdge = PLOT.treadmill.x - PLOT.cart.x - PLOT.treadmillSize.x / 2
		local middle = (cartEdge + treadmillEdge) / 2

		expect(beside(0)).toBe("cart")
		expect(beside(middle - 0.2)).toBe("cart")
		expect(beside(middle + 0.2)).toBe("treadmill")
		expect(beside(PLOT.treadmill.x - PLOT.cart.x)).toBe("treadmill")
		expect(beside(-cartEdge - 4)).toBeNil()
	end)

	it("knows no cart for who has none", function()
		Steps.push(harness, { plot = 1 })
		expect(beside(0)).toBeNil()
	end)
end)
