--!strict
-- Tests for Shop, a read of a pass that never returns: it counts as failed after PassReadSeconds and
-- is tried again, and what it says too late counts only when it is good news (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local ShopSteps = require(script.Parent.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local GATE = Vector3.new(0, 3, 0)
local NOT_READY = { ok = false, code = "not_ready" }

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local warn: any

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
	h.marketplace:sell("DoubleCoins")
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function hasDouble(session: Session): boolean
	return h.ctx.Shop.hasPass(session, "DoubleCoins")
end

local function failures(): number
	return Log.counter("Shop", "pass_read_failed")
end

-- The passes the client of `player` was told that nobody has read.
local function unreadOf(player: Player): { string }?
	ServerHarness.step(h, 0.2)
	-- Reason: Shop publishes a Types/Shop.ShopView under this key.
	return (ServerHarness.lastState(h, player, "shop") :: any).unread
end

describe("A read of a pass that never returns", function()
	it("counts as failed after 30 s and is tried again like any other", function()
		h.marketplace:holdOwns()
		local player, session = ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 29)
		expect(failures()).toBe(0)

		ServerHarness.step(h, 1)
		expect(failures()).toBe(1)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(#h.marketplace.reads).toBe(1)
		expect(unreadOf(player)).toEqual({ "DoubleCoins" })

		ServerHarness.step(h, 10)
		expect(#h.marketplace.reads).toBe(2)
		h.marketplace:answerOne(false, true)
		expect(unreadOf(player)).toBeNil()
		expect(ShopSteps.buyPass(h, session, "DoubleCoins").ok).toBe(true)
	end)

	it("keeps a pass that was known", function()
		h.marketplace:own(A, "DoubleCoins", true)
		local _, session = ServerHarness.enter(h, A, GATE)
		h.marketplace:holdOwns()
		ServerHarness.step(h, 60)
		expect(#h.marketplace.reads).toBe(2)

		ServerHarness.step(h, 30)

		expect(failures()).toBe(1)
		expect(hasDouble(session)).toBe(true)
	end)
end)

describe("The late answer of a read that was given up", function()
	it("gives the pass when Roblox says the player owns it", function()
		h.marketplace:holdOwns()
		local player, session = ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 30)

		h.marketplace:answerOne(true)

		expect(hasDouble(session)).toBe(true)
		expect(unreadOf(player)).toBeNil()
	end)

	it("changes nothing when Roblox says the player does not", function()
		h.marketplace:holdOwns()
		local player, session = ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 30)

		h.marketplace:answerOne(false)

		expect(unreadOf(player)).toEqual({ "DoubleCoins" })
		expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual(NOT_READY)
	end)
end)

describe("A read that was given up, beside a newer one", function()
	it("does not free the read that took its place", function()
		h.marketplace:holdOwns()
		ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 30)
		ServerHarness.step(h, 10)
		h.marketplace:answerOne(false)

		-- The second one still has its 30 s, and nobody asks a third time meanwhile.
		ServerHarness.step(h, 29)
		expect(#h.marketplace.reads).toBe(2)
		expect(failures()).toBe(1)
		ServerHarness.step(h, 1)
		expect(failures()).toBe(2)
	end)

	it("is old news once a newer read was answered", function()
		h.marketplace:holdOwns()
		local _, session = ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 30)
		ServerHarness.step(h, 10)
		h.marketplace:answerOne(false, true)

		h.marketplace:answerOne(true)

		expect(hasDouble(session)).toBe(false)
	end)
end)

describe("A read that outlives the visit of its player", function()
	it("writes nothing when it was given up, nor in the next visit", function()
		h.marketplace:holdOwns()
		local player = ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 30)
		h.players:leave(player)
		local sent = #h.sent[player]
		h.marketplace:answerOne(true)
		expect(#h.sent[player]).toBe(sent)

		local again, session = ServerHarness.enter(h, A, GATE)
		expect(hasDouble(session)).toBe(false)
		expect(unreadOf(again)).toEqual({ "DoubleCoins" })
	end)

	it("is not even given up when the player left first", function()
		h.marketplace:holdOwns()
		local player = ServerHarness.enter(h, A, GATE)
		ServerHarness.step(h, 10)
		h.players:leave(player)

		ServerHarness.step(h, 30)
		h.marketplace:answerOne(true)

		expect(failures()).toBe(0)
		expect(warn).never.toHaveBeenCalled()
	end)
end)
