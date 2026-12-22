--!strict
-- Tests for the shortcut of DevTools that chooses what the next trial purchase does (R001-T109,
-- decision D93): it exists only where Main hands the trial purchases, and its prompt says the mode.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local InputConfig = require(ReplicatedStorage.Shared.Config.Input)
local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 8000000004
local SPAWN = Vector3.new(0, 3, 0)
local DISABLED = { ok = false, code = "disabled" }

local h: ServerHarness.Harness?

-- Boots every module of Main with the trial purchases of a real simulator, or without them.
local function boot(devTools: boolean, withPurchases: boolean): ServerHarness.Harness
	local live = FakeMarketplace.new():asMarketplace()
	local harness = ServerHarness.boot({
		modules = HarnessModules.withDevTools(),
		devTools = devTools,
		purchases = if withPurchases then MarketplaceSim.new(live, function() end) else nil,
	})
	h = harness
	return harness
end

local function promptsOf(harness: ServerHarness.Harness): { ProximityPrompt }
	local found: { ProximityPrompt } = {}
	for _, item in harness.root:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			table.insert(found, item)
		end
	end
	return found
end

-- The prompts of the stage that speak of purchases.
local function purchasePrompts(harness: ServerHarness.Harness): { ProximityPrompt }
	local found: { ProximityPrompt } = {}
	for _, prompt in promptsOf(harness) do
		if string.find(prompt.ActionText, "Purchases", 1, true) then
			table.insert(found, prompt)
		end
	end
	return found
end

beforeEach(function()
	jest.resetModules()
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("DevTools.nextPurchase", function()
	it("goes round the five modes", function()
		local harness = boot(true, true)
		local player = ServerHarness.enter(harness, USER_ID, SPAWN)
		local prompt = purchasePrompts(harness)[1]
		expect(prompt.ActionText).toBe("Purchases: Buy")

		for _, mode in { "Cancel", "Late", "Twice", "Ahead", "Buy" } do
			expect(harness.ctx.DevTools.nextPurchase(player)).toEqual({ ok = true, value = mode })
			expect(prompt.ActionText).toBe(`Purchases: {mode}`)
		end
	end)

	it("answers disabled without the shortcuts", function()
		local harness = boot(false, true)
		local player = ServerHarness.enter(harness, USER_ID, SPAWN)

		expect(harness.ctx.DevTools.nextPurchase(player)).toEqual(DISABLED)
		expect(promptsOf(harness)).toEqual({})
	end)

	it("has no prompt and answers disabled without trial purchases", function()
		local harness = boot(true, false)
		local player = ServerHarness.enter(harness, USER_ID, SPAWN)

		expect(harness.ctx.DevTools.nextPurchase(player)).toEqual(DISABLED)
		expect(purchasePrompts(harness)).toEqual({})
	end)

	it("changes nothing for a player whose profile is not loaded", function()
		local harness = boot(true, true)
		local player = harness.players:join(USER_ID)

		expect(harness.ctx.DevTools.nextPurchase(player)).toEqual({ ok = false, code = "not_ready" })
		expect(purchasePrompts(harness)[1].ActionText).toBe("Purchases: Buy")
	end)
end)

describe("The prompt of the trial purchases", function()
	it("answers to T and ButtonR2, which nothing else uses", function()
		local harness = boot(true, true)
		local prompt = purchasePrompts(harness)[1]
		expect(prompt.KeyboardKeyCode).toBe(Enum.KeyCode.T)
		expect(prompt.GamepadKeyCode).toBe(Enum.KeyCode.ButtonR2)

		for _, other in promptsOf(harness) do
			if other ~= prompt then
				expect(other.KeyboardKeyCode).never.toBe(prompt.KeyboardKeyCode)
				expect(other.GamepadKeyCode).never.toBe(prompt.GamepadKeyCode)
			end
		end
		for _, action in InputConfig.Actions do
			expect(action.Binding.Keyboard).never.toBe(prompt.KeyboardKeyCode)
			expect(action.Binding.Gamepad).never.toBe(prompt.GamepadKeyCode)
		end
	end)
end)
