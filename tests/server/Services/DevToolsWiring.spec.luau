--!strict
-- Tests for how the shortcuts of DevTools are wired: which servers get them, decided as Main
-- decides it, and that no two prompts fight for a key. tools/arch checks that Main does so.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local InputConfig = require(ReplicatedStorage.Shared.Config.Input)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 8000000003
local SPAWN = Vector3.new(0, 3, 0)

local h: ServerHarness.Harness?

-- Boots every module of Main, with the shortcuts when `withTools`.
local function boot(withTools: boolean): ServerHarness.Harness
	local modules = HarnessModules.withDevTools()
	local harness = ServerHarness.boot({ modules = modules, devTools = withTools })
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

beforeEach(function()
	jest.resetModules()
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("DevTools wiring", function()
	it("hands no shortcuts to a published server of any other universe", function()
		local otherUniverse = DevToolsConfig.TestUniverseId + 1
		local harness = boot(DevToolsRules.isEnabled(otherUniverse, false))
		local player = ServerHarness.enter(harness, USER_ID, SPAWN)
		local tools = harness.ctx.DevTools

		expect(#promptsOf(harness)).toBe(0)
		local shortcuts: { (Player) -> unknown } = {
			tools.addBeast,
			tools.addCoins,
			tools.addSpeed,
			tools.addRebirth,
			tools.openBiomes,
			tools.spawnLegendary,
			tools.deliverBiome,
		}
		for _, shortcut in shortcuts do
			expect(shortcut(player)).toEqual({ ok = false, code = "disabled" })
		end
	end)

	it("gives every prompt its own keys", function()
		local prompts = promptsOf(boot(DevToolsRules.isEnabled(0, true)))
		expect(#prompts).toBeGreaterThan(0)
		-- A prompt in range takes its key before the game's own actions see it.
		local keys: { [Enum.KeyCode]: string } = {}
		-- Reason: the config is a record; every row of it that names a key is a game action.
		for _, row in (InputConfig :: any) :: { [string]: unknown } do
			if type(row) == "table" and (row :: any).Keyboard then
				keys[(row :: any).Keyboard] = "a game action"
				keys[(row :: any).Gamepad] = "a game action"
			end
		end

		local clashes: { string } = {}
		for _, prompt in prompts do
			for _, key in { prompt.KeyboardKeyCode, prompt.GamepadKeyCode } do
				if keys[key] then
					table.insert(clashes, `{prompt.ActionText}: {key.Name} is taken by {keys[key]}`)
				end
				keys[key] = prompt.ActionText
			end
		end
		expect(clashes).toEqual({})
	end)
end)
