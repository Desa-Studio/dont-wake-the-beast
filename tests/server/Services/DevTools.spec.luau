--!strict
-- Tests for DevTools: the shortcuts that add a beast, coins and Speed to a profile, and the board.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 8000000001
local KEY = "Player_8000000001"
local SPAWN = Vector3.new(0, 3, 0)
local TRIAL = { species = DevToolsConfig.TrialSpecies }

local h: ServerHarness.Harness?
local DevTools: Context.DevToolsService
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local stage: Folder

-- Boots every module of Main. `withTools` is what Main decides from the universe.
local function boot(withTools: boolean)
	local harness =
		ServerHarness.boot({ modules = HarnessModules.withDevTools(), devTools = withTools })
	h = harness
	DevTools, PlayerSession = harness.ctx.DevTools, harness.ctx.PlayerSession
	players, store, stage = harness.players, harness.store, harness.root
end

-- The harness of the test, once booted.
local function harness(): ServerHarness.Harness
	return assert(h, "expected a booted harness")
end

-- The text of the board that the stage shows, or nil when there is no board.
local function boardText(): string?
	local label = stage:FindFirstChildWhichIsA("TextLabel", true)
	return if label then label.Text else nil
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = nil
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("DevTools without the tools", function()
	it("builds nothing and refuses to add a beast", function()
		boot(false)
		local player = players:join(USER_ID)
		store:answer()

		local result = DevTools.addBeast(player)

		expect(result).toEqual({ ok = false, code = "disabled" })
		expect(#stage:GetChildren()).toBe(0)
		local profile = store:active(KEY)
		assert(profile, "expected an open profile session")
		expect(profile.Data.beasts).toEqual({})
	end)
end)

describe("DevTools with the tools", function()
	it("builds a prompt to use and a board to read, and leaves the ground to World", function()
		boot(true)

		expect(stage:FindFirstChildWhichIsA("SpawnLocation", true)).toBeNil()
		local prompt = stage:FindFirstChildWhichIsA("ProximityPrompt", true)
		assert(prompt, "expected a prompt on the stage")
		expect(prompt.ActionText).toBe(DevToolsConfig.PromptText)
		expect(boardText()).toBe("No profiles loaded")
	end)
end)

describe("DevTools prompt", function()
	it("has prompts that add coins and Speed beside the one that adds a beast", function()
		boot(true)
		local texts = {}
		for _, item in stage:GetDescendants() do
			if item:IsA("ProximityPrompt") then
				table.insert(texts, item.ActionText)
			end
		end

		for _, text in
			{
				DevToolsConfig.CoinsPromptText,
				DevToolsConfig.SpeedPromptText,
				DevToolsConfig.PromptText,
			}
		do
			expect(table.find(texts, text)).never.toBeNil()
		end
	end)
end)

describe("DevTools.addBeast", function()
	it("adds a beast of the trial species to the profile the store saves", function()
		boot(true)
		local player, session = ServerHarness.enter(harness(), USER_ID, SPAWN)

		local first = DevTools.addBeast(player)
		local second = DevTools.addBeast(player)

		expect(first).toEqual({ ok = true, value = 1 })
		expect(second).toEqual({ ok = true, value = 2 })
		local profile = store:active(KEY)
		assert(profile, "expected an open profile session")
		expect(profile.Data.beasts).toEqual({ TRIAL, TRIAL })
		-- Like any other delivery: the collection has it at once, not on the next entry.
		expect(harness().ctx.Collection.has(session, DevToolsConfig.TrialSpecies)).toBe(true)
	end)
end)

describe("DevTools.addBeast refused", function()
	it("says why it adds none, and leaves none in the world", function()
		boot(true)
		local player = players:join(USER_ID)
		store:answer()
		expect(DevTools.addBeast(player)).toEqual({ ok = false, code = "no_character" })

		players:spawn(player)
		local session = assert(PlayerSession.get(player), "expected a session")
		local carried = PenSteps.carry(harness(), player, session)
		expect(DevTools.addBeast(player)).toEqual({ ok = false, code = "carrying" })

		expect(harness().ctx.Trip.cargoOf(session)).toEqual({ carried })
		local all = harness().ctx.Beasts.all()
		expect(all[#all].state).toBe("Gone")
	end)

	it("refuses while the profile is still loading, and writes nothing", function()
		boot(true)
		local player = players:join(USER_ID)

		expect(DevTools.addBeast(player)).toEqual({ ok = false, code = "not_ready" })

		store:answer()
		local profile = store:active(KEY)
		assert(profile, "expected an open profile session")
		expect(profile.Data.beasts).toEqual({})
	end)

	it("refuses a player who has no session", function()
		boot(true)
		local player = players:join(USER_ID)
		store:answer()
		players:leave(player)

		expect(DevTools.addBeast(player)).toEqual({ ok = false, code = "not_ready" })
	end)
end)

describe("DevTools board", function()
	it("shows on the board what each loaded profile holds, as it changes", function()
		boot(true)
		expect(boardText()).toBe("No profiles loaded")
		local player = ServerHarness.enter(harness(), USER_ID, SPAWN)
		expect(boardText()).toBe("Player8000000001: 0 beasts")

		DevTools.addBeast(player)
		expect(boardText()).toBe("Player8000000001: 1 beast")

		players:leave(player)
		expect(boardText()).toBe("No profiles loaded")
	end)

	it("shows a beast that the player delivered to the pen", function()
		boot(true)
		local player, session = ServerHarness.enter(harness(), USER_ID, SPAWN)

		PenSteps.carryHome(harness(), player, session)

		expect(boardText()).toBe("Player8000000001: 1 beast")
	end)

	it("updates the board after a sale", function()
		boot(true)
		local _, session =
			PenSteps.seeded(harness(), USER_ID, { beasts = PenSteps.beasts(2, TRIAL.species) })
		expect(boardText()).toBe("Player8000000001: 2 beasts")

		local sale = { index = 1, species = TRIAL.species }
		assert(ServerHarness.act(harness(), session, "SellBeast", sale).ok, "expected a sale")

		expect(boardText()).toBe("Player8000000001: 1 beast")
	end)

	it("shows the beasts a returning player had saved", function()
		boot(true)
		store:seed(KEY, {
			version = 1,
			createdAt = 1765500000,
			beasts = { { species = DevToolsConfig.TrialSpecies } },
		})
		players:join(USER_ID)
		store:answer()

		expect(boardText()).toBe("Player8000000001: 1 beast")
	end)
end)

describe("DevTools shortcuts through the pen", function()
	it("adds a beast through the pen and refuses it when the pen is full", function()
		boot(true)
		local player = ServerHarness.enter(harness(), USER_ID, SPAWN)
		for count = 1, 10 do
			expect(DevTools.addBeast(player)).toEqual({ ok = true, value = count })
		end

		expect(DevTools.addBeast(player)).toEqual({ ok = false, code = "pen_full" })
		local session = assert(PlayerSession.get(player), "expected a session")
		expect(#assert(session.profile).beasts).toBe(10)
	end)

	it("adds 10,000 uncollected coins", function()
		boot(true)
		local player = players:join(USER_ID)
		store:answer()
		local session = assert(PlayerSession.get(player), "expected a session")
		local Pen = assert(harness().ctx.Pen, "expected the pen")

		expect(DevTools.addCoins(player)).toEqual({ ok = true, value = DevToolsConfig.TrialCoins })
		expect(Pen.uncollectedOf(session).value).toBe(DevToolsConfig.TrialCoins)
		expect(harness().ctx.Wallet.balanceOf(session)).toBe(0)
	end)

	it("adds no coins and no Speed where the server has no shortcuts", function()
		boot(false)
		local player = players:join(USER_ID)
		store:answer()

		expect(DevTools.addCoins(player)).toEqual({ ok = false, code = "disabled" })
		expect(DevTools.addSpeed(player)).toEqual({ ok = false, code = "disabled" })
	end)

	it("adds 5,000 Speed to the player's profile", function()
		boot(true)
		local player = players:join(USER_ID)
		store:answer()

		expect(DevTools.addSpeed(player)).toEqual({ ok = true, value = DevToolsConfig.TrialSpeed })
		expect(DevToolsConfig.TrialSpeed).toBe(5000)
		local profile = assert(store:active(KEY), "expected an open profile session")
		expect(profile.Data.speed).toBe(5000)
	end)
end)
