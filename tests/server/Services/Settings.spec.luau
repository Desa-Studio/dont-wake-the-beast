--!strict
-- Tests for Settings: what a player chose about the sound, the music and the effects is told to
-- their client when they enter, changed field by field and there the next time (decision D98).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
-- Longer than between two messages of PlayerStateSync.
local SYNC_SECONDS = 0.2
local DEFAULTS = { sound = true, music = true, effects = "Auto", pajamas = true }
-- The only one of the three that is not as the game starts.
local QUIET = { sound = true, music = false, effects = "Auto", pajamas = true }

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The settings the client of `player` was last told.
local function told(player: Player): unknown
	return ServerHarness.lastState(h, player, "settings")
end

-- Every setting, with the pajamas on.
local function all(sound: boolean, music: boolean, effects: string): { [string]: unknown }
	return { sound = sound, music = music, effects = effects, pajamas = true }
end

describe("Settings", function()
	it("sends the defaults to a new player", function()
		local player = PenSteps.seeded(h, A, {})

		expect(told(player)).toEqual(DEFAULTS)
	end)

	it("sends a returning player what they chose", function()
		local player = PenSteps.seeded(h, A, { settings = QUIET })

		expect(told(player)).toEqual(QUIET)
	end)
end)

describe("Settings changes", function()
	it("saves every setting", function()
		local player, session = PenSteps.seeded(h, A, {})
		local chosen = { sound = false, music = false, effects = "Low", pajamas = true }

		expect(ServerHarness.act(h, session, "SetSettings", chosen).ok).toBe(true)
		ServerHarness.run(h, SYNC_SECONDS)
		expect(told(player)).toEqual(chosen)
		-- Out at once: nothing waits for a later save.
		h.players:leave(player)

		expect(PenSteps.saved(h, A).settings).toEqual(chosen)
	end)

	it("keeps the settings a change does not name", function()
		local player, session = PenSteps.seeded(h, A, { settings = QUIET })

		ServerHarness.act(h, session, "SetSettings", { sound = false })
		ServerHarness.run(h, SYNC_SECONDS)

		expect(told(player)).toEqual(all(false, false, "Auto"))
	end)

	it("keeps one player's settings from another's", function()
		local one, session = PenSteps.seeded(h, A, {})
		local other = PenSteps.seeded(h, A + 1, {})

		ServerHarness.act(h, session, "SetSettings", { music = false })
		ServerHarness.run(h, SYNC_SECONDS)

		expect(told(one)).toEqual(QUIET)
		expect(told(other)).toEqual(DEFAULTS)
	end)

	it("changes nothing for a session that is not ready", function()
		h.store:seed(PenSteps.keyOf(A), PenSteps.profile({ settings = QUIET }))
		local player = h.players:join(A)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")

		local answer = ServerHarness.act(h, session, "SetSettings", { sound = false })
		h.store:answer()
		ServerHarness.run(h, SYNC_SECONDS)

		expect(answer).toEqual({ ok = false, code = "not_ready" })
		expect(told(player)).toEqual(QUIET)
	end)
end)

describe("Settings and the vibration", function()
	it("saves whether the player wants it, and touches nothing else", function()
		local player, session = PenSteps.seeded(h, A, { settings = QUIET })

		expect(ServerHarness.act(h, session, "SetSettings", { vibration = false }).ok).toBe(true)
		ServerHarness.run(h, SYNC_SECONDS)

		local chosen: { [string]: unknown } = all(true, false, "Auto")
		chosen.vibration = false
		expect(told(player)).toEqual(chosen)
		h.players:leave(player)
		expect(PenSteps.saved(h, A).settings).toEqual(chosen)
	end)

	it("refuses anything but on and off", function()
		local _, session = PenSteps.seeded(h, A, {})
		local args = { vibration = "strong" :: any }

		expect(ServerHarness.act(h, session, "SetSettings", args).ok).toBe(false)
	end)
end)
