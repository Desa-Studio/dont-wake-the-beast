--!strict
-- Tests for Leaderboard (decision D140): the list of players shows the Speed of now, the store keeps the
-- best one there ever was, and a store that fails or never answers changes nothing for anybody.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Leaderboard)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 8123456789
local OTHER_ID = 8123456790
local KEY = `Player_{USER_ID}`
-- The Speed of the profile that RebirthSteps.e14 makes: enough for the first rebirth.
local READY_SPEED = 2500

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

-- A player with `speed` enters.
local function enter(speed: number): (Player, Session)
	return PenSteps.seeded(h, USER_ID, { speed = speed })
end

-- The scores the store was asked to keep, in order.
local function asked(): { number }
	local scores = {}
	for _, entry in h.scores.asked do
		table.insert(scores, entry.score)
	end
	return scores
end

-- What the list shows of `player` now.
local function shown(player: Player): { speed: number, rebirths: number }?
	local all = h.stats[player] or {}
	return all[#all]
end

beforeEach(function()
	jest.resetModules()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Leaderboard in the list of players", function()
	it("shows nobody until their profile is loaded, and saves nothing of them", function()
		local player = h.players:join(USER_ID)
		ServerHarness.step(h, Config.SaveSeconds)
		h.players:leave(player)

		expect(shown(player)).toBeNil()
		expect(asked()).toEqual({})
	end)

	it("shows the Speed, whole, and the rebirths of who enters", function()
		local player = PenSteps.seeded(h, USER_ID, { speed = 120.75, rebirths = 3 })

		expect(shown(player)).toEqual({ speed = 120, rebirths = 3 })
	end)

	it("follows the Speed every ShowSeconds, not every tick", function()
		local player, session = enter(100)
		local before = #h.stats[player]
		for _ = 1, 8 do
			h.ctx.Treadmill.addSpeed(session, 10)
			ServerHarness.step(h, Config.ShowSeconds / 8)
		end

		expect(shown(player)).toEqual({ speed = 180, rebirths = 0 })
		expect(#h.stats[player] - before).toBe(1)
	end)

	it("goes back to 0 at once after a rebirth", function()
		local player, session = RebirthSteps.enter(h, USER_ID, RebirthSteps.e14(h))
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")

		expect(shown(player)).toEqual({ speed = 0, rebirths = 1 })
	end)
end)

describe("Leaderboard in the store", function()
	it("keeps the Speed of who enters under a key with their UserId", function()
		enter(120.75)

		expect(h.scores.asked).toEqual({ { key = KEY, score = 120 } })
	end)

	it("never lowers a best Speed the store already had", function()
		h.scores.saved[KEY] = 9000
		local player, session = enter(100)
		h.ctx.Treadmill.addSpeed(session, 50)
		ServerHarness.step(h, Config.SaveSeconds)
		h.players:leave(player)

		expect(h.scores.saved[KEY]).toBe(9000)
		-- And once it knows of it, it does not ask again for less.
		expect(asked()).toEqual({ 100 })
	end)

	it("writes once for two changes within SaveSeconds", function()
		local _, session = enter(100)
		h.ctx.Treadmill.addSpeed(session, 50)
		ServerHarness.step(h, Config.SaveSeconds / 2)
		h.ctx.Treadmill.addSpeed(session, 50)
		ServerHarness.step(h, Config.SaveSeconds / 2)
		ServerHarness.step(h, Config.SaveSeconds)

		expect(asked()).toEqual({ 100, 200 })
	end)
end)

describe("Leaderboard and a rebirth", function()
	it("writes at once the Speed it took away, and only then", function()
		local player, session = RebirthSteps.enter(h, USER_ID, RebirthSteps.e14(h))
		h.ctx.Treadmill.addSpeed(session, 70)
		ServerHarness.step(h, Config.ShowSeconds)
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")

		expect(asked()).toEqual({ READY_SPEED, READY_SPEED + 70 })
		h.players:leave(player)
		expect(asked()).toEqual({ READY_SPEED, READY_SPEED + 70 })
	end)

	it("writes nothing when the store has the Speed it took away", function()
		local _, session = RebirthSteps.enter(h, USER_ID, RebirthSteps.e14(h))
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")
		ServerHarness.step(h, Config.SaveSeconds)

		expect(asked()).toEqual({ READY_SPEED })
	end)

	it("counts what was trained right before it", function()
		local _, session = RebirthSteps.enter(h, USER_ID, RebirthSteps.e14(h))
		assert(RebirthSteps.act(h, session, "TreadmillMount").ok, "expected a training")
		ServerHarness.step(h, Config.ShowSeconds / 2)
		assert(RebirthSteps.act(h, session, "TreadmillDismount").ok, "expected to get off")
		local trained = math.floor(RebirthSteps.profileOf(session).speed)
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")
		ServerHarness.step(h, Config.SaveSeconds)

		expect(trained > READY_SPEED).toBe(true)
		expect(h.scores.saved[KEY]).toBe(trained)
	end)
end)

describe("Leaderboard on the way out", function()
	it("saves what was not saved, the training in progress included", function()
		local player, session = RebirthSteps.enter(h, USER_ID, { speed = 100 })
		assert(RebirthSteps.act(h, session, "TreadmillMount").ok, "expected a training")
		h.clock:advance(1)
		h.players:leave(player)

		local final = math.floor(PenSteps.saved(h, USER_ID).speed)
		expect(final > 100).toBe(true)
		expect(asked()).toEqual({ 100, final })
	end)

	it("writes nothing when the store has it all", function()
		local player = enter(100)
		h.players:leave(player)
		ServerHarness.step(h, Config.SaveSeconds)

		expect(asked()).toEqual({ 100 })
	end)

	it("saves what is left when the store ends the profile and nobody leaves", function()
		local _, session = enter(100)
		h.ctx.Treadmill.addSpeed(session, 50)
		h.ctx.PlayerSession.markEnded(session)
		ServerHarness.step(h, 0)
		ServerHarness.step(h, Config.SaveSeconds)

		expect(asked()).toEqual({ 100, 150 })
	end)
end)

-- A player who enters with `speed`, gains 50 and leaves; then the store has all the time to answer.
local function playAndLeave(speed: number)
	local player, session = enter(speed)
	h.ctx.Treadmill.addSpeed(session, 50)
	ServerHarness.step(h, Config.SaveSeconds)
	h.ctx.Treadmill.addSpeed(session, 50)
	h.players:leave(player)
	ServerHarness.step(h, Config.AnswerSeconds)
end

describe("Leaderboard with a store that fails", function()
	it("counts each failure and saves the profile all the same", function()
		h.scores.mode = "throws"
		playAndLeave(100)

		expect(asked()).toEqual({ 100, 150, 200 })
		expect(Log.counter("Leaderboard", "store_failed")).toBe(3)
		expect(PenSteps.saved(h, USER_ID).speed).toBe(200)
		expect(h.store:active(KEY)).toBeNil()
	end)

	it("tries again what failed once SaveSeconds pass", function()
		h.scores.mode = "throws"
		enter(100)
		h.scores.mode = "works"
		ServerHarness.step(h, Config.SaveSeconds)

		expect(h.scores.saved[KEY]).toBe(100)
	end)

	it("makes nobody wait for a store that never answers, and counts it", function()
		h.scores.mode = "hangs"
		playAndLeave(100)

		expect(asked()).toEqual({ 100, 150, 200 })
		expect(Log.counter("Leaderboard", "store_silent")).toBe(3)
		expect(PenSteps.saved(h, USER_ID).speed).toBe(200)
		expect(h.store:active(KEY)).toBeNil()
	end)

	it("asks for everybody when the server closes, without waiting for the first answer", function()
		h.scores.mode = "hangs"
		local _, one = enter(100)
		local _, other = PenSteps.seeded(h, OTHER_ID, { speed = 300 })
		h.ctx.Treadmill.addSpeed(one, 50)
		h.ctx.Treadmill.addSpeed(other, 50)
		h.store:close()
		ServerHarness.step(h, 0)

		local scores = asked()
		table.sort(scores)
		expect(scores).toEqual({ 100, 150, 300, 350 })
	end)
end)

describe("Leaderboard without a store, as in Studio", function()
	it("shows the list all the same and counts no failure", function()
		-- Reason: the harness always has a store; Leaderboard reads this field at every save.
		local deps = h.ctx.deps :: any
		deps.bestSpeeds = nil
		local player, session = enter(100)
		h.ctx.Treadmill.addSpeed(session, 50)
		ServerHarness.step(h, Config.SaveSeconds)

		expect(shown(player)).toEqual({ speed = 150, rebirths = 0 })
		h.players:leave(player)
		expect(asked()).toEqual({})
		expect(Log.counter("Leaderboard", "store_failed")).toBe(0)
		expect(Log.counter("Leaderboard", "store_silent")).toBe(0)
		expect(PenSteps.saved(h, USER_ID).speed).toBe(150)
	end)
end)
