--!strict
-- Tests for Persistence with a profile an older version of the game saved: it loads migrated to
-- the current version, and the store keeps the migrated profile (decisions D64, D74, D79, D92
-- and D97).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)
local profileV2 = require(ReplicatedStorage.Tests.fixtures.ProfileV2)
local profileV3 = require(ReplicatedStorage.Tests.fixtures.ProfileV3)
local profileV5 = require(ReplicatedStorage.Tests.fixtures.ProfileV5)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Reason: saved data is plain tables, whatever the Profile type says today.
type Saved = { [string]: any }

-- Boots PlayerSession and Persistence on a store that holds `saved` under the key of `userId`,
-- lets that player join and answers the load. Returns the player, the session and the store.
local function load(userId: number, saved: Saved)
	-- The services keep their state in the module, so each test loads a fresh copy.
	jest.resetModules()
	local PlayerSession: Context.PlayerSessionService =
		require(ServerScriptService.Server.Services.PlayerSession)
	local Persistence: Context.PersistenceService =
		require(ServerScriptService.Server.Services.Persistence)
	local players = FakePlayers.new()
	local store = FakeProfileStore.new(ProfileRules.template())
	local clock = FakeClock.new(1000)
	Lifecycle.run({ PlayerSession, Persistence }, {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		profileStore = store:asStore(),
		frame = Signal.new(),
	})
	store:seed(`Player_{userId}`, saved, 1765497600)

	local player = players:join(userId)
	store:answer()

	local session = assert(PlayerSession.get(player), "expected an open session")
	return player, session, store, players
end

describe("Persistence with a version 1 profile", function()
	it("loads it as version 13 with the same beasts, and saves it so on the way out", function()
		local player, session, store, players = load(104, profileV1())

		expect(session.state).toBe("ready")
		local migrated = ProfileRules.migrate(profileV1())
		expect(migrated.version).toBe(13)
		expect(migrated.beasts).toEqual(profileV1().beasts)
		expect(session.profile).toEqual(migrated)
		players:leave(player)
		expect(store:saved("Player_104")).toEqual(migrated)
	end)
end)

describe("Persistence with a version 2 profile", function()
	it("loads it as version 13 with every field it had, and saves it so on the way out", function()
		local player, session, store, players = load(105, profileV2())

		expect(session.state).toBe("ready")
		local expected = profileV2()
		expected.version = 13
		expected.speed = 0
		expected.rebirths = 0
		expected.drinkUntil = 0
		expected.biomes = {}
		expected.cartBroken = false
		expected.speedStep = 0
		expected.secondChances = 0
		expected.tutorialStep = 7
		expected.purchaseIds = {}
		expected.collection = { meadow_common = { Normal = true, Golden = true } }
		expected.collectionClaimed = {}
		expected.settings = { sound = true, music = true, effects = "Auto", pajamas = true }
		expected.goalsDone = 0
		expected.collectionDue = {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0
		expect(session.profile).toEqual(expected)
		players:leave(player)
		expect(store:saved("Player_105")).toEqual(expected)
	end)
end)

describe("Persistence with a version 3 profile", function()
	it("loads it as version 13 with every field it had, and saves it so on the way out", function()
		local player, session, store, players = load(106, profileV3())

		expect(session.state).toBe("ready")
		local expected = profileV3()
		expected.version = 13
		expected.biomes = {}
		expected.cartBroken = false
		expected.speedStep = 0
		expected.secondChances = 0
		expected.tutorialStep = 7
		expected.purchaseIds = {}
		expected.collection = { meadow_common = { Normal = true, Golden = true } }
		expected.collectionClaimed = {}
		expected.settings = { sound = true, music = true, effects = "Auto", pajamas = true }
		expected.goalsDone = 0
		expected.collectionDue = {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0
		expect(session.profile).toEqual(expected)
		players:leave(player)
		expect(store:saved("Player_106")).toEqual(expected)
	end)
end)

describe("Persistence with a version 5 profile", function()
	it("loads it as version 13 with every field it had, and saves it so on the way out", function()
		local player, session, store, players = load(107, profileV5())

		expect(session.state).toBe("ready")
		local expected = profileV5()
		expected.version, expected.tutorialStep = 13, 7
		expected.collection = { meadow_common = { Normal = true, Golden = true } }
		expected.collectionClaimed = {}
		expected.settings = { sound = true, music = true, effects = "Auto", pajamas = true }
		expected.goalsDone = 0
		expected.collectionDue = {}
		expected.codes, expected.referrals, expected.wasReferred, expected.companion =
			{}, 0, false, ""
		expected.goalTally = { big = {}, giant = false, errands = 0, count = 0 }
		expected.peddler, expected.dreamsDone = { visit = 0, shelves = {} }, 0
		expect(session.profile).toEqual(expected)
		players:leave(player)
		expect(store:saved("Player_107")).toEqual(expected)
	end)
end)
