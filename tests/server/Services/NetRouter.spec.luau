--!strict
-- Tests for NetRouter: a validated action runs once per opId, a failing handler answers
-- server_error, and what the router keeps of a player goes when the player does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type Session = Context.Session

local SCOPE = "NetRouter"
local PROFILE: Profile.Profile = {
	version = 13,
	createdAt = 0,
	beasts = {},
	dreamsDone = 0,
	coins = 0,
	uncollected = 0,
	settledAt = 0,
	upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
	speed = 0,
	rebirths = 0,
	drinkUntil = 0,
	biomes = {},
	cartBroken = false,
	speedStep = 0,
	secondChances = 0,
	tutorialStep = 0,
	purchaseIds = {},
	collection = {},
	collectionClaimed = {},
	settings = { sound = true, music = true, effects = "Auto", pajamas = true },
	goalsDone = 0,
	collectionDue = {},
	codes = {},
	referrals = 0,
	wasReferred = false,
	companion = "",
	goalTally = { big = {}, giant = false, errands = 0, count = 0 },
	peddler = { visit = 0, shelves = {} },
}
local NOT_READY = { ok = false, code = "not_ready" }
local RATE_LIMITED = { ok = false, code = "rate_limited" }
local SERVER_ERROR = { ok = false, code = "server_error" }

-- The router reads its actions from Infra/Net/Actions; the tests declare their own, one per trait.
jest.mock(ReplicatedStorage.Shared.Infra.Net.Actions, function()
	return {
		Ping = { args = {}, rate = { 5, 5 }, mutating = false },
		Look = { args = { beastId = Schema.id() }, rate = { 2, 10 }, mutating = false },
		Feed = { args = { amount = Schema.int(1, 10) }, rate = { 5, 5 }, mutating = true },
		-- Mutating and left without a handler, for the tests that bring their own.
		Buy = { args = {}, rate = { 5, 5 }, mutating = true },
		Orphan = { args = {}, rate = { 5, 5 }, mutating = false },
	}
end)

local h: ServerHarness.Harness
local NetRouter: Context.NetRouterService
local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers
local runs: number

-- Joins a player whose profile is already loaded.
local function joinReady(userId: number): Session
	local session = PlayerSession.get(players:join(userId))
	assert(session, "expected an open session for the player")
	PlayerSession.markReady(session, PROFILE)
	return session
end

-- Registers a handler that counts its runs in `runs` and then does what `body` says.
local function handleCounting(
	name: string,
	body: (session: Session, args: ActionArgs) -> ActionResult
)
	NetRouter.handle(name, function(session: Session, args: ActionArgs)
		runs += 1
		return body(session, args)
	end)
end

local function echo(_session: Session, args: ActionArgs): ActionResult
	return Result.ok(args)
end

local function throw(): ActionResult
	error("handler broke")
end

-- Look takes a beast id, 2 calls every 10 s, and changes nothing.
local function look(session: Session?, beastId: unknown, opId: unknown): ActionResult
	return NetRouter.dispatch(session, "Look", { beastId = beastId }, opId)
end

-- Feed and Buy change state, so each call carries an opId.
local function feed(session: Session, opId: unknown): ActionResult
	return NetRouter.dispatch(session, "Feed", { amount = 2 }, opId)
end

local function buy(session: Session, opId: unknown): ActionResult
	return NetRouter.dispatch(session, "Buy", {}, opId)
end

-- Makes the call a real client would, through what the router gave the transport.
local function callFrom(player: Player, name: string, args: ActionArgs, opId: string?): ActionResult
	local invoke = h.answer
	assert(invoke, "expected the router to listen on the transport")
	return invoke(player, name, args, opId)
end

-- Keeps the expected warnings out of the test output and returns the spy that saw them.
local function silenceWarn()
	return jest.spyOn(Log, "warn").mockImplementation(function() end)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads fresh copies.
	jest.resetModules()
	h = ServerHarness.boot({ modules = { "PlayerSession", "NetRouter" } })
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	NetRouter, PlayerSession, players = h.ctx.NetRouter, h.ctx.PlayerSession, h.players
	runs = 0
	handleCounting("Look", echo)
	handleCounting("Feed", echo)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("NetRouter.dispatch repeated opIds", function()
	it("runs a mutating action once when the same opId arrives twice", function()
		local session = joinReady(1)

		local first = feed(session, "op-1")
		local second = feed(session, "op-1")

		expect(runs).toBe(1)
		expect(first).toEqual({ ok = true, value = { amount = 2 } })
		expect(second).toBe(first)

		feed(session, "op-2")
		expect(runs).toBe(2)
	end)

	it("keeps the opIds of each player apart", function()
		feed(joinReady(1), "op-1")
		feed(joinReady(2), "op-1")

		expect(runs).toBe(2)
	end)

	it("answers in_progress to a repeat that arrives before the first run has finished", function()
		local session = joinReady(1)
		handleCounting("Buy", function()
			coroutine.yield()
			return Result.ok("bought")
		end)
		local first: ActionResult? = nil
		local request = coroutine.create(function()
			first = buy(session, "op-1")
		end)

		coroutine.resume(request)
		-- In its own thread: if the repeat ran the handler again, it would park there, not here.
		local during: ActionResult? = nil
		coroutine.wrap(function()
			during = buy(session, "op-1")
		end)()
		coroutine.resume(request)
		local after = buy(session, "op-1")

		expect(runs).toBe(1)
		expect(during).toEqual({ ok = false, code = "in_progress" })
		expect(first).toEqual({ ok = true, value = "bought" })
		expect(after).toBe(first)
	end)
end)

describe("NetRouter.dispatch handler failures", function()
	it("returns server_error and logs when the handler throws", function()
		local warn = silenceWarn()
		handleCounting("Buy", throw)

		expect(buy(joinReady(1), "op-1")).toEqual(SERVER_ERROR)
		expect(Log.counter(SCOPE, "server_error")).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(warn.mock.calls[1][1]).toBe(SCOPE)
		expect(warn.mock.calls[1][2]).toContain("Buy")
		expect(warn.mock.calls[1][2]).toContain("handler broke")
	end)

	it("does not run a mutating action again after it threw under the same opId", function()
		local session = joinReady(1)
		silenceWarn()
		handleCounting("Buy", throw)

		buy(session, "op-1")

		expect(buy(session, "op-1")).toEqual(SERVER_ERROR)
		expect(runs).toBe(1)
	end)

	it("returns server_error for a declared action that nobody handles", function()
		local warn = silenceWarn()

		expect(NetRouter.dispatch(joinReady(1), "Orphan", {}, nil)).toEqual(SERVER_ERROR)
		expect(warn).toHaveBeenCalledTimes(1)
	end)
end)

describe("NetRouter when a session closes", function()
	-- SessionClosing is fired by hand for a session that stays ready: a new session is a new key
	-- and starts clean anyway, so only this shows that what was kept got released.
	it("releases the rate limit of the player", function()
		local session = joinReady(1)
		look(session, "b1", nil)
		look(session, "b1", nil)
		expect(look(session, "b1", nil)).toEqual(RATE_LIMITED)

		PlayerSession.SessionClosing:Fire(session)

		expect(look(session, "b1", nil).ok).toBe(true)
	end)

	it("releases the opIds of the player", function()
		local session = joinReady(1)
		feed(session, "op-1")

		PlayerSession.SessionClosing:Fire(session)

		feed(session, "op-1")
		expect(runs).toBe(2)
	end)
end)

describe("NetRouter.handle", function()
	it("throws for an action that is not declared", function()
		expect(function()
			NetRouter.handle("Nope", echo)
		end).toThrow("Nope")
	end)

	it("throws for an action that already has a handler", function()
		expect(function()
			NetRouter.handle("Look", echo)
		end).toThrow("Look")
	end)
end)

describe("NetRouter on the transport", function()
	it("answers a client call with the session of the player who made it", function()
		local session = joinReady(7)
		local seen: Session? = nil
		handleCounting("Buy", function(caller: Session)
			seen = caller
			return Result.ok("bought")
		end)

		expect(callFrom(session.player, "Buy", {}, "op-1")).toEqual({ ok = true, value = "bought" })
		expect(seen).toBe(session)
	end)

	it("answers not_ready to a call from a player without a session", function()
		local session = joinReady(7)
		players:leave(session.player)

		expect(callFrom(session.player, "Look", { beastId = "b1" }, nil)).toEqual(NOT_READY)
	end)

	it("answers Ping itself", function()
		local session = joinReady(7)

		expect(callFrom(session.player, "Ping", {}, nil)).toEqual({ ok = true, value = true })
	end)
end)
