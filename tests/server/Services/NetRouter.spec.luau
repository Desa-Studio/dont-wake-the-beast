--!strict
-- Tests for NetRouter: every client action is validated, in the order of the guide, before it runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Schema = require(ReplicatedStorage.Shared.Infra.Net.Schema)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type ActionArgs = Context.ActionArgs
type ActionResult = Context.ActionResult
type Session = Context.Session
type Invoke = (player: Player, name: unknown, args: unknown, opId: unknown) -> ActionResult

local SCOPE = "NetRouter"
local PROFILE: Profile.Profile = { version = 1, createdAt = 0, beasts = {} }
local BAD_REQUEST = { ok = false, code = "bad_request" }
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

local NetRouter: Context.NetRouterService
local PlayerSession: Context.PlayerSessionService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local players: FakePlayers.FakePlayers
local clock: FakeClock.FakeClock
-- What the router handed to the transport: the entry point of a real client call.
local invoke: Invoke?
local runs: number

local function boot()
	local deps: Context.ServerDeps = {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		frame = Signal.new(),
		net = {
			onAction = function(handle: Invoke)
				invoke = handle
			end,
			sendState = function() end,
			sendNotice = function() end,
		},
	}
	Lifecycle.run({ PlayerSession, NetRouter }, deps)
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
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	NetRouter = require(ServerScriptService.Server.Services.NetRouter)
	players = FakePlayers.new()
	clock = FakeClock.new(500)
	invoke = nil
	runs = 0
	boot()
	handleCounting("Look", echo)
	handleCounting("Feed", echo)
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
