--!strict
-- Tests for the shortcuts of DevTools for the trials of sprint 5 (R001-T059): a rebirth for free,
-- every biome open and a Legendary now, each behind its own prompt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local InputConfig = require(ReplicatedStorage.Shared.Config.Input)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 8000000002
local SPAWN = Vector3.new(0, 3, 0)
-- The prompts of the earlier sprints, which these three must not clash with.
local EARLIER: { { keyboard: Enum.KeyCode, gamepad: Enum.KeyCode } } = {
	{ keyboard = DevToolsConfig.PromptKey, gamepad = Enum.KeyCode.None },
	{ keyboard = DevToolsConfig.CoinsPromptKey, gamepad = DevToolsConfig.CoinsPromptGamepadKey },
	{ keyboard = DevToolsConfig.SpeedPromptKey, gamepad = DevToolsConfig.SpeedPromptGamepadKey },
}

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	local modules = HarnessModules.withDevTools()
	h = ServerHarness.boot({ modules = modules, devTools = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The prompt of the stage that says `text`.
local function promptOf(text: string): ProximityPrompt
	for _, item in h.root:GetDescendants() do
		if item:IsA("ProximityPrompt") and item.ActionText == text then
			return item
		end
	end
	error(`no prompt says "{text}"`)
end

describe("DevTools for the carts, the biomes and the Legendary", function()
	it("adds a rebirth, opens every biome and asks for a Legendary", function()
		local player = ServerHarness.enter(h, USER_ID, SPAWN)

		expect(h.ctx.DevTools.addRebirth(player)).toEqual({ ok = true, value = 1 })
		-- Swamp, Canyon, Frost and Volcano, the biomes after Meadow.
		expect(h.ctx.DevTools.openBiomes(player)).toEqual({ ok = true, value = 4 })
		local spawned = h.ctx.DevTools.spawnLegendary(player)
		expect(spawned).toEqual({ ok = true, value = h.ctx.Legendary.current() })
	end)

	it("refuses a player whose profile is not loaded", function()
		local player = h.players:join(USER_ID)

		expect(h.ctx.DevTools.addRebirth(player)).toEqual({ ok = false, code = "not_ready" })
		expect(h.ctx.DevTools.openBiomes(player)).toEqual({ ok = false, code = "not_ready" })
		expect(h.ctx.DevTools.spawnLegendary(player)).toEqual({ ok = false, code = "not_ready" })
	end)

	it("builds three more prompts with keys clear of the game's", function()
		local texts = {
			DevToolsConfig.RebirthPromptText,
			DevToolsConfig.BiomesPromptText,
			DevToolsConfig.LegendaryPromptText,
		}
		local taken = table.clone(EARLIER)
		for _, action in InputConfig.Actions do
			local binding = action.Binding
			table.insert(taken, { keyboard = binding.Keyboard, gamepad = binding.Gamepad })
		end

		for _, text in texts do
			local prompt = promptOf(text)
			for _, keys in taken do
				expect(prompt.KeyboardKeyCode).never.toBe(keys.keyboard)
				expect(prompt.GamepadKeyCode).never.toBe(keys.gamepad)
			end
			table.insert(
				taken,
				{ keyboard = prompt.KeyboardKeyCode, gamepad = prompt.GamepadKeyCode }
			)
		end
		expect(texts).toEqual({ "Add a rebirth", "Open every biome", "Spawn a Legendary" })
	end)
end)

describe("DevTools for the mutations", function()
	it("puts to sleep a beast of each mutation in turns, in Swamp from the plaza", function()
		local player = ServerHarness.enter(h, USER_ID, SPAWN)
		for _, mutation in { "Golden", "Crystal", "Shadow", "Golden" } do
			local made = h.ctx.DevTools.spawnWonder(player)
			assert(made.ok, "expected a beast")
			local beast = assert(h.ctx.Beasts.get(made.value), "expected its record")
			expect(beast.mutation).toBe(mutation)
			expect(beast.state).toBe("Sleeping")
			expect(WorldLayout.biomeAt(beast.position.Z)).toBe("Swamp")
			expect(beast.position.Y > 0).toBe(true)
		end
	end)

	it("calls a star, one at a time, behind prompts of its own", function()
		local player = ServerHarness.enter(h, USER_ID, SPAWN)
		expect(h.ctx.DevTools.callStar(player)).toEqual({ ok = true, value = true })
		expect(h.ctx.DevTools.callStar(player)).toEqual({ ok = false, code = "none" })
		expect(promptOf(DevToolsConfig.WonderPromptText).KeyboardKeyCode).toBe(
			DevToolsConfig.WonderPromptKey
		)
		expect(promptOf(DevToolsConfig.StarPromptText).KeyboardKeyCode).toBe(
			DevToolsConfig.StarPromptKey
		)
	end)
end)

describe("DevTools.nextNight", function()
	it("jumps to a little before the next night of each kind, in turns", function()
		local player = ServerHarness.enter(h, USER_ID, SPAWN)
		local kinds = {}
		for index = 1, 7 do
			local result = h.ctx.DevTools.nextNight(player)
			assert(result.ok, "expected a night")
			kinds[index] = result.value
			local moment = NightRules.at(h.ctx.Night.now())
			expect(moment.startsAt - h.ctx.Night.now() <= NightConfig.TrialLeadSeconds).toBe(true)
		end
		expect(kinds).toEqual({
			"Normal",
			"Golden",
			"Long",
			"Legendary",
			"Peddler",
			"GoldenHour",
			"Normal",
		})
	end)
end)

describe("The shortcut of the giants", function()
	it("wakes them up in turns, and not while one is awake", function()
		local player = ServerHarness.enter(h, USER_ID, SPAWN)
		local prompt = promptOf(DevToolsConfig.GiantPromptText)
		expect(prompt.KeyboardKeyCode).toBe(DevToolsConfig.GiantPromptKey)
		local GiantTrial = require(ServerScriptService.Server.Services.DevTools.GiantTrial)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")
		local use = GiantTrial.prompt(h.ctx, function()
			return { ok = true, value = session } :: any
		end).use
		expect(use(player)).toEqual({ ok = true, value = "Tortoise" })
		expect(use(player)).toEqual({ ok = false, code = "none" })
		ServerHarness.run(h, 95)
		expect(use(player)).toEqual({ ok = true, value = "Bull" })
	end)
end)
