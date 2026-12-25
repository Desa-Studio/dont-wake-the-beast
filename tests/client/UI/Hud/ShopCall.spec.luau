--!strict
-- Tests for ShopCall: the button of the shop calls in the visit where the tutorial ends, while the next step of
-- the ladder is for sale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
end)

afterEach(function()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Whether the button pulses: Motion holds one more pulse than without it.
local function pulses(): boolean
	return require(UI.Motion).activeCount() > 0
end

-- The player ends the tutorial in this visit.
local function endTutorial()
	ShopSteps.pushRaw(harness, { tutorial = { step = 6 } })
	ShopSteps.pushRaw(harness, {}, { "tutorial" })
end

describe("ShopCall", function()
	it("calls while the next step is for sale, until the shop was opened once", function()
		local screen = require(UI.Hud.PanelButtons).build(stage, ctx)
		endTutorial()
		ShopSteps.push(harness, { step = 1, forSale = { "SpeedX2" } })
		expect(pulses()).toBe(false)

		ShopSteps.push(harness, { step = 1, forSale = { "SpeedX2", "SpeedX4" } })
		expect(pulses()).toBe(true)

		ctx.PanelControls.open("Shop")
		ctx.PanelControls.close()
		ShopSteps.push(harness, { step = 2, forSale = { "SpeedX8" } })
		expect(pulses()).toBe(false)
		screen.destroy()
	end)

	it("waits for the tutorial to end, and starts then", function()
		local screen = require(UI.Hud.PanelButtons).build(stage, ctx)
		ShopSteps.pushRaw(harness, { tutorial = { step = 6 } })
		ShopSteps.push(harness, { forSale = { "SpeedX2" } })
		expect(pulses()).toBe(false)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		expect(pulses()).toBe(true)
		screen.destroy()
	end)

	it("is still for who comes back with the tutorial done", function()
		local screen = require(UI.Hud.PanelButtons).build(stage, ctx)
		ShopSteps.push(harness, { step = 1, forSale = { "SpeedX2", "SpeedX4" } })
		expect(pulses()).toBe(false)
		screen.destroy()
	end)

	it("leaves nothing connected nor pulsing when the buttons are taken down", function()
		local before = ShopSteps.followers(ctx)
		local screen = require(UI.Hud.PanelButtons).build(stage, ctx)
		endTutorial()
		ShopSteps.push(harness, { forSale = { "SpeedX2" } })
		expect(pulses()).toBe(true)
		expect(ShopSteps.followers(ctx)).never.toEqual(before)

		screen.destroy()

		expect(ShopSteps.followers(ctx)).toEqual(before)
		expect(pulses()).toBe(false)
	end)
end)
