--!strict
-- Tests for NetRouter's checks: every client action is validated, in the order of the guide,
-- before it runs, and every refusal is counted.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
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
local BAD_REQUEST = { ok = false, code = "bad_request" }
local NOT_READY = { ok = false, code = "not_ready" }
local RATE_LIMITED = { ok = false, code = "rate_limited" }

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
local clock: FakeClock.FakeClock
local runs: number

-- Boots the router on fresh modules; the handlers come after, from the test.
local function boot()
	jest.resetModules()
	h = ServerHarness.boot({ modules = { "PlayerSession", "NetRouter" } })
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	NetRouter, PlayerSession = h.ctx.NetRouter, h.ctx.PlayerSession
	players, clock = h.players, h.clock
	runs = 0
end

-- Joins a player and returns the session, still loading.
local function join(userId: number): Session
	local session = PlayerSession.get(players:join(userId))
	assert(session, "expected an open session for the player")
	return session
end

-- Joins a player whose profile is already loaded.
local function joinReady(userId: number): Session
	local session = join(userId)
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

-- Look takes a beast id, 2 calls every 10 s, and changes nothing.
local function look(session: Session?, beastId: unknown, opId: unknown): ActionResult
	return NetRouter.dispatch(session, "Look", { beastId = beastId }, opId)
end

-- Feed changes state, so each call carries an opId.
local function feed(session: Session, opId: unknown): ActionResult
	return NetRouter.dispatch(session, "Feed", { amount = 2 }, opId)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads fresh copies.
	boot()
	handleCounting("Look", echo)
	handleCounting("Feed", echo)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("NetRouter.dispatch shape checks", function()
	it("rejects an unknown action with bad_request", function()
		local session = joinReady(1)

		expect(NetRouter.dispatch(session, "Nope", {}, nil)).toEqual(BAD_REQUEST)
		expect(NetRouter.dispatch(session, 42, {}, nil)).toEqual(BAD_REQUEST)
		expect(NetRouter.dispatch(session, nil, {}, nil)).toEqual(BAD_REQUEST)
		expect(Log.counter(SCOPE, "bad_request")).toBe(3)
	end)

	it("rejects arguments outside the action's schema with bad_request", function()
		local session = joinReady(1)

		expect(look(session, 7, nil)).toEqual(BAD_REQUEST)
		expect(NetRouter.dispatch(session, "Look", { beastId = "b1", coins = 9 }, nil)).toEqual(
			BAD_REQUEST
		)
		expect(NetRouter.dispatch(session, "Look", nil, nil)).toEqual(BAD_REQUEST)
		expect(runs).toBe(0)
	end)

	it("rejects a mutating action without a well-formed opId with bad_request", function()
		local session = joinReady(1)

		expect(feed(session, nil)).toEqual(BAD_REQUEST)
		expect(feed(session, "not an id")).toEqual(BAD_REQUEST)
		expect(feed(session, 5)).toEqual(BAD_REQUEST)
		expect(runs).toBe(0)
	end)

	it("does not read the opId of an action that changes nothing", function()
		expect(look(joinReady(1), "b1", "not an id").ok).toBe(true)
	end)
end)

describe("NetRouter.dispatch session checks", function()
	it("rejects before the session is ready with not_ready", function()
		local loading = join(1)

		expect(look(loading, "b1", nil)).toEqual(NOT_READY)
		expect(look(nil, "b1", nil)).toEqual(NOT_READY)
		expect(runs).toBe(0)
		expect(Log.counter(SCOPE, "not_ready")).toBe(2)
	end)

	it("rejects a session that is closing with not_ready", function()
		local session = joinReady(1)
		players:leave(session.player)

		expect(look(session, "b1", nil)).toEqual(NOT_READY)
		expect(runs).toBe(0)
	end)
end)

describe("NetRouter.dispatch rate limit", function()
	it("applies the per-action rate limit", function()
		local session = joinReady(1)

		expect(look(session, "b1", nil).ok).toBe(true)
		expect(look(session, "b1", nil).ok).toBe(true)
		expect(look(session, "b1", nil)).toEqual(RATE_LIMITED)
		expect(Log.counter(SCOPE, "rate_limited")).toBe(1)

		-- The limit is per action and per player.
		expect(feed(session, "op-1").ok).toBe(true)
		expect(look(joinReady(2), "b1", nil).ok).toBe(true)

		-- Look refills 2 calls every 10 s: 5 s give one back.
		clock:advance(5)
		expect(look(session, "b1", nil).ok).toBe(true)
		expect(look(session, "b1", nil)).toEqual(RATE_LIMITED)
	end)
end)

describe("NetRouter.dispatch order of checks", function()
	it("checks shape before rate limit, and rate limit before the handler", function()
		local session = joinReady(1)
		look(session, "b1", nil)
		look(session, "b1", nil)
		expect(runs).toBe(2)

		-- Over the limit, a malformed request is still answered for its shape...
		expect(look(session, 7, nil)).toEqual(BAD_REQUEST)
		-- ...and a well-formed one stops at the limit, before the handler.
		expect(look(session, "b1", nil)).toEqual(RATE_LIMITED)
		expect(runs).toBe(2)
	end)

	it("checks the rate limit before a repeated opId", function()
		local session = joinReady(1)
		for _ = 1, 5 do
			expect(feed(session, "op-1").ok).toBe(true)
		end

		-- Feed allows 5 calls every 5 s; the sixth is refused even though its answer is known.
		expect(feed(session, "op-1")).toEqual(RATE_LIMITED)
		expect(runs).toBe(1)
	end)

	it("checks the rate limit before whether the session is ready", function()
		local loading = join(1)

		expect(look(loading, "b1", nil)).toEqual(NOT_READY)
		expect(look(loading, "b1", nil)).toEqual(NOT_READY)
		expect(look(loading, "b1", nil)).toEqual(RATE_LIMITED)
	end)
end)

describe("NetRouter refusal counts", function()
	it("counts a refusal that the handler returns", function()
		handleCounting("Buy", function()
			return Result.fail("too_soon")
		end)

		expect(NetRouter.dispatch(joinReady(1), "Buy", {}, "op-1")).toEqual({
			ok = false,
			code = "too_soon",
		})
		expect(Log.counter(SCOPE, "too_soon")).toBe(1)
	end)

	it("counts an in_progress answer", function()
		local session = joinReady(1)
		handleCounting("Buy", function()
			coroutine.yield()
			return Result.ok("bought")
		end)
		local request = coroutine.create(function()
			NetRouter.dispatch(session, "Buy", {}, "op-1")
		end)

		coroutine.resume(request)
		-- In its own thread: if the repeat ran the handler again, it would park there, not here.
		local during: ActionResult? = nil
		coroutine.wrap(function()
			during = NetRouter.dispatch(session, "Buy", {}, "op-1")
		end)()
		coroutine.resume(request)

		expect(during).toEqual({ ok = false, code = "in_progress" })
		expect(Log.counter(SCOPE, "in_progress")).toBe(1)
	end)
end)

describe("NetRouter actions without a handler", function()
	it("counts and warns once per declared action without a handler, after every start", function()
		ServerHarness.destroy(h)
		-- Fresh modules, and no handler but the Ping that NetRouter answers itself.
		boot()
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		task.wait()
		task.wait()

		-- Look, Feed, Buy and Orphan of the declared actions.
		expect(Log.counter(SCOPE, "missing_handler")).toBe(4)
		expect(warn).toHaveBeenCalledTimes(4)
		local named: { string } = {}
		for _, call in warn.mock.calls do
			table.insert(named, string.match(call[2], '"(%w+)"') or call[2])
		end
		table.sort(named)
		expect(named).toEqual({ "Buy", "Feed", "Look", "Orphan" })
	end)
end)
