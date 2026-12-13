--!strict
-- Tests for Persistence with a profile an older version of the game saved: it loads migrated to
-- the current version, and the store keeps the migrated profile (decision D64).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local KEY = "Player_104"

describe("Persistence with a version 1 profile", function()
	it("loads it as version 2 with the same beasts, and saves it so on the way out", function()
		-- The services keep their state in the module, so the test loads a fresh copy.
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
		})
		store:seed(KEY, profileV1(), 1765497600)

		local player = players:join(104)
		store:answer()

		local session = assert(PlayerSession.get(player), "expected an open session")
		expect(session.state).toBe("ready")
		local migrated = ProfileRules.migrate(profileV1())
		expect(migrated.version).toBe(2)
		expect(migrated.beasts).toEqual(profileV1().beasts)
		expect(session.profile).toEqual(migrated)
		players:leave(player)
		expect(store:saved(KEY)).toEqual(migrated)
	end)
end)
