--!strict
-- Tests for Shop, passes: what they add to the coins the pen made while the player was away, and that
-- one bought after it adds nothing (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local HOUR = 3600

local h: ServerHarness.Harness
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))
local warn: any

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- A player with one Common, 1 coin a second, who was away for `seconds`.
local function enter(seconds: number): (Player, Session)
	local beasts = PenSteps.beasts(1, "meadow_common")
	return PenSteps.seeded(h, A, { beasts = beasts, settledAt = h.wallNow() - seconds })
end

-- The coins on the pen of `session` now.
local function onPen(session: Session): number
	return EconomyRules.accrued(h.ctx.Pen.uncollectedOf(session), h.clock:now())
end

-- What the client of `player` was last told of the time away.
local function told(player: Player): any
	return ServerHarness.lastState(h, player, "absence")
end

local function hasDouble(session: Session): boolean
	return h.ctx.Shop.hasPass(session, "DoubleCoins")
end

describe("The absence of a player with 2x Coins", function()
	it("pays the absence doubled when the pass is read late", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local player, session = enter(HOUR)
		expect(h.ctx.Shop.passesKnown(session)).toBe(false)
		expect(onPen(session)).toBeCloseTo(HOUR)

		h.marketplace:releaseOwns()

		expect(onPen(session)).toBeCloseTo(2 * HOUR)
		ServerHarness.step(h, 0.2)
		expect(told(player)).toEqual({ coins = 2 * HOUR, seconds = HOUR, isMost = false })
	end)

	it("pays the absence doubled once", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local _, session = enter(HOUR)
		-- Read after the pen opened: the absence is completed here, and never again.
		h.marketplace:releaseOwns()
		expect(onPen(session)).toBeCloseTo(2 * HOUR)

		-- Two more reads, one of them after the pass went away and came back.
		h.marketplace:own(A, "DoubleCoins", false)
		ServerHarness.step(h, 60)
		h.marketplace:own(A, "DoubleCoins", true)
		ServerHarness.step(h, 60)

		expect(onPen(session)).toBeCloseTo(2 * HOUR + 2 * 60 + 60)
	end)

	it("completes the absence after a read that failed", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:failOwns(1)
		local _, session = enter(HOUR)
		ServerHarness.step(h, 9)
		expect(onPen(session)).toBeCloseTo(HOUR + 9)

		ServerHarness.step(h, 1)

		expect(onPen(session)).toBeCloseTo(2 * HOUR + 10)
	end)
end)

describe("What the client hears of an absence whose passes are read late", function()
	it("hears of it at once, and that there may be more to come", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local player = enter(HOUR)

		ServerHarness.step(h, 0.2)

		expect(told(player)).toEqual({
			coins = HOUR,
			seconds = HOUR,
			isMost = false,
			isPartial = true,
		})
	end)

	it("hears that it is all once every pass was read, also with none owned", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:holdOwns()
		local player = enter(HOUR)

		h.marketplace:releaseOwns("DoubleCoins")
		ServerHarness.step(h, 0.2)
		expect(told(player).isPartial).toBe(true)

		h.marketplace:releaseOwns("AutoCollect")
		ServerHarness.step(h, 0.2)
		expect(told(player)).toEqual({ coins = HOUR, seconds = HOUR, isMost = false })
	end)

	it("hears it once when the passes were read before, and never again", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		local player = enter(HOUR)
		ServerHarness.step(h, 0.2)
		expect(told(player)).toEqual({ coins = 2 * HOUR, seconds = HOUR, isMost = false })

		-- The pass goes away: what the time away paid does not change.
		h.marketplace:own(A, "DoubleCoins", false)
		ServerHarness.step(h, 60)
		ServerHarness.step(h, 0.2)

		expect(ServerHarness.stateCount(h, player, "absence")).toBe(1)
	end)
end)

describe("The most an absence pays, with 2x Coins", function()
	it("doubles the most an absence pays too, when the pass is read late", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local _, session = PenSteps.seeded(h, A, {
			beasts = PenSteps.beasts(5, "meadow_epic"),
			rebirths = 1,
			settledAt = h.wallNow() - 2 * HOUR,
		})
		expect(onPen(session)).toBeCloseTo(75000)

		h.marketplace:releaseOwns()

		expect(onPen(session)).toBeCloseTo(150000)
	end)
end)

describe("The absence with the passes read one by one", function()
	it("pays the absence once when the passes are read one by one", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		h.marketplace:releaseOwns("DoubleCoins")
		local _, session = enter(HOUR)
		expect(onPen(session)).toBeCloseTo(2 * HOUR)

		h.marketplace:releaseOwns("AutoCollect")

		expect(h.ctx.Shop.passesKnown(session)).toBe(true)
		expect(onPen(session)).toBeCloseTo(2 * HOUR)
	end)

	it("pays what each pass adds to the absence as it is read", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local _, session = enter(HOUR)

		-- The other pass may take long, or never be read.
		h.marketplace:releaseOwns("DoubleCoins")
		expect(h.ctx.Shop.passesKnown(session)).toBe(false)
		expect(onPen(session)).toBeCloseTo(2 * HOUR)

		h.marketplace:releaseOwns("AutoCollect")
		expect(onPen(session)).toBeCloseTo(2 * HOUR)
	end)
end)

describe("An absence that nobody completes", function()
	it("counts an absence whose player left before every pass was read", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:holdOwns()
		h.players:leave((enter(0)))
		expect(Log.counter("Pen", "absence_incomplete")).toBe(0)

		h.players:leave((PenSteps.seeded(h, A + 1, {
			beasts = PenSteps.beasts(1, "meadow_common"),
			settledAt = h.wallNow() - HOUR,
		})))

		expect(Log.counter("Pen", "absence_incomplete")).toBe(1)
	end)

	it("adds nothing to the absence without passes", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:holdOwns()
		local _, session = enter(HOUR)

		h.marketplace:releaseOwns()

		expect(onPen(session)).toBeCloseTo(HOUR)
		expect(warn).never.toHaveBeenCalled()
	end)
end)

describe("A pass bought before its first read", function()
	it("does not double the absence made before the purchase", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:holdOwns()
		local _, session = enter(HOUR)

		-- With Roblox's own Shop button: ours does not sell a pass that was not read.
		h.marketplace:closePrompt(session.player, "DoubleCoins", true)
		expect(onPen(session)).toBeCloseTo(HOUR)
		expect(h.ctx.Shop.passesKnown(session)).toBe(false)
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:releaseOwns()

		expect(h.ctx.Shop.passesKnown(session)).toBe(true)
		expect(hasDouble(session)).toBe(true)
		expect(onPen(session)).toBeCloseTo(HOUR)
	end)

	it("does not double it either for the second of two bought within 5 s", function()
		h.marketplace:sell("AutoCollect", "DoubleCoins")
		h.marketplace:holdOwns()
		local _, session = enter(HOUR)

		-- The second one gets no read of its own so soon, but it was bought all the same.
		h.marketplace:closePrompt(session.player, "AutoCollect", true)
		h.marketplace:closePrompt(session.player, "DoubleCoins", true)
		h.marketplace:own(A, "AutoCollect", true)
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:releaseOwns()

		expect(hasDouble(session)).toBe(true)
		expect(onPen(session)).toBeCloseTo(HOUR)
	end)
end)
