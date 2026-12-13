--!strict
-- Tests for DevTools: the shortcut that adds a beast to a profile, for trials of the save.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require(ReplicatedStorage.Packages.Signal)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local InputConfig = require(ReplicatedStorage.Shared.Config.Input)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 8000000001
local KEY = "Player_8000000001"

local DevTools: Context.DevToolsService
local Persistence: Context.PersistenceService
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local clock: FakeClock.FakeClock
local stage: Folder
local delivered: Packages.Signal<Context.Session, string>

-- Boots the services against the fakes. `withTools` is what Main decides from the universe.
local function boot(withTools: boolean)
	-- Stands in for Trip, of which DevTools only hears the deliveries.
	local trip = {
		name = "Trip",
		init = function() end,
		start = function() end,
		BeastDelivered = delivered,
	}
	Lifecycle.run({ PlayerSession, Persistence, trip, DevTools }, {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		profileStore = store:asStore(),
		devTools = if withTools then { stage = stage } else nil,
	})
end

-- The text of the board that the stage shows, or nil when there is no board.
local function boardText(): string?
	local label = stage:FindFirstChildWhichIsA("TextLabel", true)
	return if label then label.Text else nil
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	Persistence = require(ServerScriptService.Server.Services.Persistence)
	DevTools = require(ServerScriptService.Server.Services.DevTools)
	players = FakePlayers.new()
	store = FakeProfileStore.new(ProfileRules.template())
	clock = FakeClock.new(1000)
	stage = Instance.new("Folder")
	delivered = Signal.new()
end)

afterEach(function()
	stage:Destroy()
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
	it("leaves the keys and buttons of the game actions alone", function()
		boot(true)
		local prompt = stage:FindFirstChildWhichIsA("ProximityPrompt", true)
		assert(prompt, "expected a prompt on the stage")

		-- A prompt in range takes its key before the game's own actions see it.
		for _, binding in { InputConfig.Capture, InputConfig.Sprint, InputConfig.Calm } do
			expect(prompt.KeyboardKeyCode).never.toBe(binding.Keyboard)
			expect(prompt.GamepadKeyCode).never.toBe(binding.Gamepad)
		end
	end)
end)

describe("DevTools.addBeast", function()
	it("adds a beast of the trial species to the profile the store saves", function()
		boot(true)
		local player = players:join(USER_ID)
		store:answer()

		local first = DevTools.addBeast(player)
		local second = DevTools.addBeast(player)

		expect(first).toEqual({ ok = true, value = 1 })
		expect(second).toEqual({ ok = true, value = 2 })
		local profile = store:active(KEY)
		assert(profile, "expected an open profile session")
		expect(profile.Data.beasts).toEqual({
			{ species = DevToolsConfig.TrialSpecies },
			{ species = DevToolsConfig.TrialSpecies },
		})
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
		local player = players:join(USER_ID)
		expect(boardText()).toBe("No profiles loaded")

		store:answer()
		expect(boardText()).toBe("Player8000000001: 0 beasts")

		DevTools.addBeast(player)
		expect(boardText()).toBe("Player8000000001: 1 beast")

		players:leave(player)
		expect(boardText()).toBe("No profiles loaded")
	end)

	it("shows a beast that the player delivered to the pen", function()
		boot(true)
		local player = players:join(USER_ID)
		store:answer()
		local session = PlayerSession.get(player)
		local profile = session and session.profile
		assert(session and profile, "expected a loaded profile")

		-- What Trip does on a delivery: the beast goes into the profile and the fact is published.
		table.insert(profile.beasts, { species = DevToolsConfig.TrialSpecies })
		delivered:Fire(session, "beast-1")

		expect(boardText()).toBe("Player8000000001: 1 beast")
	end)

	it("shows the beasts a returning player had saved", function()
		store:seed(KEY, {
			version = 1,
			createdAt = 1765500000,
			beasts = { { species = DevToolsConfig.TrialSpecies } },
		})
		boot(true)
		players:join(USER_ID)
		store:answer()

		expect(boardText()).toBe("Player8000000001: 1 beast")
	end)
end)
