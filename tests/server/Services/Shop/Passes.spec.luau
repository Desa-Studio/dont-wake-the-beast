--!strict
-- Tests for Shop, passes: when they are read, what a read that fails or is late does, and the coins
-- of the pen and of an absence that a pass doubles (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(script.Parent.ShopSteps)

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

local function hasDouble(session: Session): boolean
	return h.ctx.Shop.hasPass(session, "DoubleCoins")
end

describe("Passes", function()
	it("reads the passes when the player joins", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:own(A, "DoubleCoins", true)

		local player, session = enter(0)

		expect(hasDouble(session)).toBe(true)
		expect(h.ctx.Shop.hasPass(session, "AutoCollect")).toBe(false)
		expect(h.ctx.Shop.passesKnown(session)).toBe(true)
		expect(ServerHarness.lastState(h, player, "shop")).toEqual({
			step = 0,
			passes = { "DoubleCoins" },
			forSale = { "DoubleCoins", "AutoCollect" },
			secondChances = 0,
		})
	end)

	it("doubles the pen from the purchase on", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		ServerHarness.step(h, 10)
		expect(ShopSteps.buyPass(h, session, "DoubleCoins").ok).toBe(true)

		h.marketplace:closePrompt(player, "DoubleCoins", true)

		-- One second went by to ask for it.
		expect(onPen(session)).toBeCloseTo(11)
		ServerHarness.step(h, 10)
		expect(onPen(session)).toBeCloseTo(31)
	end)
end)

describe("A pass of the player", function()
	it("sells no pass the player already has", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		local _, session = enter(0)

		expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual({
			ok = false,
			code = "already_owned",
		})
	end)

	it("never writes a pass in the profile", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		local player = enter(0)
		h.marketplace:closePrompt(player, "DoubleCoins", true)
		h.marketplace:closePrompt(player, "AutoCollect", true)
		h.players:leave(player)

		local fields, saved = PenSteps.profile({}), PenSteps.saved(h, A)
		for field in saved do
			expect({ field, fields[field] ~= nil }).toEqual({ field, true })
		end
		expect({ saved.speedStep, saved.secondChances, #saved.purchaseIds }).toEqual({ 0, 0, 0 })
	end)
end)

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
		-- The player was already greeted.
		expect(ServerHarness.stateCount(h, player, "offlineEarned")).toBe(1)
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

	it("settles the absence when the last read changes nothing", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local _, session = enter(HOUR)
		h.marketplace:releaseOwns("DoubleCoins")
		expect(onPen(session)).toBeCloseTo(HOUR)

		h.marketplace:releaseOwns("AutoCollect")

		expect(onPen(session)).toBeCloseTo(2 * HOUR)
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

describe("A pass that Roblox does not confirm", function()
	it("keeps a pass just bought while Roblox still says no", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		h.marketplace:closePrompt(player, "DoubleCoins", true)

		for _ = 1, 29 do
			ServerHarness.step(h, 10)
			expect(hasDouble(session)).toBe(true)
		end
	end)

	it("drops it if Roblox never confirms it", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		h.marketplace:closePrompt(player, "DoubleCoins", true)

		for _ = 1, 30 do
			ServerHarness.step(h, 10)
		end

		expect(hasDouble(session)).toBe(false)
		expect(h.ctx.Pen.rateOf(session)).toBe(1)
	end)

	it("drops it at once when Roblox had confirmed it", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		h.marketplace:closePrompt(player, "DoubleCoins", true)
		h.marketplace:own(A, "DoubleCoins", true)
		ServerHarness.step(h, 60)
		h.marketplace:own(A, "DoubleCoins", false)

		ServerHarness.step(h, 60)

		expect(hasDouble(session)).toBe(false)
	end)
end)

describe("A pass read again", function()
	it("keeps the pass when a read fails", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		local _, session = enter(0)
		h.marketplace:failOwns(2)
		h.marketplace:own(A, "DoubleCoins", false)

		ServerHarness.step(h, 60)
		expect(hasDouble(session)).toBe(true)
		ServerHarness.step(h, 10)
		expect(hasDouble(session)).toBe(true)
		expect(warn).toHaveBeenCalledTimes(1)
		expect(Log.counter("Shop", "pass_read_failed")).toBe(2)

		-- 10 s after a failure, and not 60, it is read again.
		ServerHarness.step(h, 10)
		expect(hasDouble(session)).toBe(false)
	end)

	it("takes the benefit away when Roblox says it is gone", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:own(A, "DoubleCoins", true)
		local _, session = enter(0)
		h.marketplace:own(A, "DoubleCoins", false)
		ServerHarness.step(h, 59)
		expect(hasDouble(session)).toBe(true)

		ServerHarness.step(h, 1)

		expect(hasDouble(session)).toBe(false)
		-- What it made until then stays doubled.
		expect(onPen(session)).toBeCloseTo(120)
		ServerHarness.step(h, 10)
		expect(onPen(session)).toBeCloseTo(130)
	end)

	it("ignores a read that ends after the player left", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:holdOwns()
		local player = enter(0)
		h.players:leave(player)

		h.marketplace:releaseOwns()

		expect(warn).never.toHaveBeenCalled()
	end)
end)
