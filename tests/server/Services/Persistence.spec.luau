--!strict
-- Tests for Persistence: the profile of each session is loaded, or the player does not get in.
-- What happens when a session ends is in PersistenceSessionEnd.spec.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
local profileV1 = require(ReplicatedStorage.Tests.fixtures.ProfileV1)
local profileV2 = require(ReplicatedStorage.Tests.fixtures.ProfileV2)
local profileV5 = require(ReplicatedStorage.Tests.fixtures.ProfileV5)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

-- The text of the task sheet, word for word: it is what the player reads.
local LOAD_FAILED = "We couldn't load your data. Your progress is safe. Please rejoin."
-- Seconds between two attempts that come back without a profile before their time (D68).
local RETRY_SECONDS = 5

local Persistence: Context.PersistenceService
local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local clock: FakeClock.FakeClock

-- Boots the two services against the fakes, the way Main does against the real ones.
local function boot()
	Lifecycle.run({ PlayerSession, Persistence }, {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		profileStore = store:asStore(),
		frame = Signal.new(),
	})
end

-- Lets the wait before the next attempt run out, as the server clock would, and answers that
-- attempt. Persistence waits frame by frame, so one frame passes after the clock moves.
local function answerAfterRetryWait()
	clock:advance(RETRY_SECONDS)
	task.wait()
	store:answer()
end

-- Returns the session of `player` and fails the test when there is none.
local function sessionOf(player: Player): Session
	return assert(PlayerSession.get(player), "expected an open session for the player")
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	Persistence = require(ServerScriptService.Server.Services.Persistence)
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	players = FakePlayers.new()
	store = FakeProfileStore.new(ProfileRules.template())
	clock = FakeClock.new(1000)
end)

describe("Persistence at boot", function()
	it("refuses to boot without a profile store", function()
		expect(function()
			Lifecycle.run({ PlayerSession, Persistence }, { players = players:asService() })
		end).toThrow("deps.profileStore is missing")
	end)
end)

describe("Persistence when a player joins", function()
	it("marks the session ready after a successful load", function()
		boot()
		local ready: { Session } = {}
		PlayerSession.SessionReady:Connect(function(session: Session)
			table.insert(ready, session)
		end)

		local session = sessionOf(players:join(8000000001))
		expect(session.state).toBe("loading")
		store:answer()

		-- The key is made of the UserId, which is what the deletion of a user's data goes by.
		local profile = store:active("Player_8000000001")
		assert(profile, "expected an open profile session under the player's key")
		expect(session.state).toBe("ready")
		-- The very table the store saves: what a service writes in the session's profile is kept.
		expect(session.profile).toBe(profile.Data)
		expect(profile.UserIds).toEqual({ 8000000001 })
		expect(ready).toEqual({ session })
	end)

	it("gives a new player the template, created when the store says the profile was", function()
		boot()
		store.now = 1765500000

		local session = sessionOf(players:join(102))
		store:answer()

		local expected = ProfileRules.template()
		ProfileRules.markCreated(expected, 1765500000)
		expect(session.profile).toEqual(expected)
	end)

	it("loads the profile of a player who was in the server before it started", function()
		local player = players:join(104)

		boot()
		store:answer()

		expect(sessionOf(player).state).toBe("ready")
	end)
end)

describe("Persistence when the load fails", function()
	it("kicks the player after three failed loads and writes nothing", function()
		boot()
		store:failNext(3)

		local player = players:join(201)
		store:answer()
		answerAfterRetryWait()
		answerAfterRetryWait()

		expect(players:kickMessage(player)).toBe(LOAD_FAILED)
		expect(store:starts("Player_201")).toBe(3)
		expect(store:saved("Player_201")).toBeNil()
		expect(store:active("Player_201")).toBeNil()
		expect(PlayerSession.get(player)).toBeNil()
		expect(Log.counter("Persistence", "load_failed")).toBe(1)
	end)

	it("makes the session ready when the third load goes through", function()
		boot()
		store:failNext(2)

		local player = players:join(202)
		store:answer()
		answerAfterRetryWait()
		answerAfterRetryWait()

		expect(store:starts("Player_202")).toBe(3)
		expect(sessionOf(player).state).toBe("ready")
		expect(players:kickMessage(player)).toBeNil()
	end)
end)

describe("Persistence when one attempt goes wrong", function()
	it("gives up a load that outlasts its time and starts the next one", function()
		boot()
		local player = players:join(203)

		-- The store is still silent when the 90 s of one attempt are up.
		clock:advance(90)
		store:answer()

		-- The first call was told to cancel; the second started at once, since the first one used
		-- up its time, and got through.
		expect(store:starts("Player_203")).toBe(2)
		expect(sessionOf(player).state).toBe("ready")
	end)

	it("lets one attempt run for up to 90 s", function()
		boot()
		local player = players:join(205)

		-- What the store needs to take the session of a server that crashed, and some margin.
		clock:advance(89)
		store:answer()

		expect(store:starts("Player_205")).toBe(1)
		expect(sessionOf(player).state).toBe("ready")
	end)

	it("counts a call that the store refuses by throwing as a failed load", function()
		boot()
		local first = players:join(204)
		store:answer()

		-- The same account again while its profile is still open here: the store throws.
		local second = players:join(204)
		store:answer()
		answerAfterRetryWait()
		answerAfterRetryWait()

		expect(players:kickMessage(second)).toBe(LOAD_FAILED)
		expect(store:starts("Player_204")).toBe(4)
		expect(sessionOf(first).state).toBe("ready")
		expect(players:kickMessage(first)).toBeNil()
	end)
end)

describe("Persistence between two attempts", function()
	it("waits 5 s before trying again when the store answers nil at once", function()
		boot()
		store:failNext(1)
		local player = players:join(206)

		store:answer()
		task.wait()
		expect(store:starts("Player_206")).toBe(1)
		clock:advance(RETRY_SECONDS - 1)
		task.wait()
		expect(store:starts("Player_206")).toBe(1)

		clock:advance(1)
		task.wait()
		expect(store:starts("Player_206")).toBe(2)
		store:answer()
		expect(sessionOf(player).state).toBe("ready")
	end)

	it("does not try again once the store is closing", function()
		boot()
		local player = players:join(207)

		store:close()
		store:answer()
		clock:advance(RETRY_SECONDS)
		task.wait()

		expect(store:starts("Player_207")).toBe(1)
		expect(players:kickMessage(player)).toBe(Config.ServerClosingMessage)
		expect(Log.counter("Persistence", "load_failed")).toBe(0)
	end)
end)

describe("Persistence with a profile saved earlier", function()
	it("hands a returning player the profile as it was saved", function()
		boot()
		store:seed("Player_103", profileV2(), 1765497600)
		store.now = 1800000000

		local session = sessionOf(players:join(103))
		store:answer()

		expect(session.state).toBe("ready")
		expect(session.profile).toEqual((ProfileRules.migrate(profileV2())))
	end)

	it("kicks the player and leaves a profile of a newer version as it was", function()
		boot()
		local newer = profileV1()
		newer.version = ProfileRules.CURRENT_VERSION + 1
		newer.pens = { "meadow" }
		store:seed("Player_301", newer)

		local player = players:join(301)
		store:answer()

		expect(players:kickMessage(player)).toBe(LOAD_FAILED)
		-- One call: asking again would read the same profile. Its session is closed, so the next
		-- server can open it, and the data went back untouched.
		expect(store:starts("Player_301")).toBe(1)
		expect(store:active("Player_301")).toBeNil()
		expect(store:saved("Player_301")).toEqual(newer)
		expect(Log.counter("Persistence", "profile_unreadable")).toBe(1)
	end)
end)

describe("Persistence with a profile it can mend", function()
	it("counts a mended profile", function()
		boot()
		local saved = profileV5()
		saved.settings = { sound = "loud", music = false, effects = "Ultra", pajamas = true }
		saved.beasts[1].size = "Huge"
		store:seed("Player_108", saved, 1765497600)

		local session = sessionOf(players:join(108))
		store:answer()

		expect(session.state).toBe("ready")
		local profile = assert(session.profile, "expected a profile")
		expect(profile.settings).toEqual({
			sound = true,
			music = false,
			effects = "Auto",
			pajamas = true,
		})
		expect(profile.beasts).toEqual(profileV5().beasts)
		expect(profile.coins).toBe(250)
		-- One for each thing mended: two settings and a size.
		expect(Log.counter("Persistence", "profile_mended")).toBe(3)
	end)

	it("counts nothing for a profile that came whole", function()
		boot()
		store:seed("Player_109", profileV5(), 1765497600)

		local session = sessionOf(players:join(109))
		store:answer()

		expect(session.state).toBe("ready")
		expect(Log.counter("Persistence", "profile_mended")).toBe(0)
	end)
end)

describe("Persistence with a profile it can read only halfway", function()
	it("kicks the player and leaves the profile as it was saved", function()
		-- Returns a saved profile that lacks the field `missing` and holds a string in `wrong`.
		local function unreadable(missing: string, wrong: string)
			local saved = profileV1()
			saved[missing] = nil
			saved[wrong] = "not what the template holds"
			return saved
		end
		boot()
		-- The fields are read in no promised order: in one of the two profiles the missing field
		-- comes before the one that stops the load, and filling it must not reach the store.
		store:seed("Player_302", unreadable("createdAt", "beasts"))
		store:seed("Player_303", unreadable("beasts", "createdAt"))

		local first, second = players:join(302), players:join(303)
		store:answer()

		expect(players:kickMessage(first)).toBe(LOAD_FAILED)
		expect(players:kickMessage(second)).toBe(LOAD_FAILED)
		-- Ending the session always saves, so what it saves has to be what was there.
		expect(store:active("Player_302")).toBeNil()
		expect(store:active("Player_303")).toBeNil()
		expect(store:saved("Player_302")).toEqual(unreadable("createdAt", "beasts"))
		expect(store:saved("Player_303")).toEqual(unreadable("beasts", "createdAt"))
	end)
end)
