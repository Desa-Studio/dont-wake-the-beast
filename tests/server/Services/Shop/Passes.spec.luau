--!strict
-- Tests for Shop, passes: when they are read, what a read that fails does, what the word of the
-- client is worth, and the coins of the pen that a pass doubles (decision D87).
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

-- Lets `seconds` pass in steps of half a second, as frames do.
local function wait(seconds: number)
	for _ = 1, seconds * 2 do
		ServerHarness.step(h, 0.5)
	end
end

-- How many reads of a pass Roblox was asked for while `act` ran.
local function readsIn(act: () -> ()): number
	local before = #h.marketplace.reads
	act()
	return #h.marketplace.reads - before
end

-- The passes the client of `player` was told that Roblox has to confirm.
local function pendingOf(player: Player): { string }?
	ServerHarness.step(h, 0.2)
	-- Reason: Shop publishes a Types/Shop.ShopView under this key.
	return (ServerHarness.lastState(h, player, "shop") :: any).pending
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

		h.marketplace:own(A, "DoubleCoins", true)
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
		local player, session = enter(0)
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:own(A, "AutoCollect", true)
		ShopSteps.purchasePass(h, session, "DoubleCoins")
		ShopSteps.purchasePass(h, session, "AutoCollect")
		h.players:leave(player)

		local fields, saved = PenSteps.profile({}), PenSteps.saved(h, A)
		for field in saved do
			expect({ field, fields[field] ~= nil }).toEqual({ field, true })
		end
		expect({ saved.speedStep, saved.secondChances, #saved.purchaseIds }).toEqual({ 0, 0, 0 })
	end)
end)

describe("A close that proves nothing", function()
	it("gives nothing for a close without a prompt", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		local player, session = enter(0)
		local closes = 0
		h.ctx.Shop.PromptClosed:Connect(function()
			closes += 1
		end)

		h.marketplace:closePrompt(player, "DoubleCoins", true)
		expect(hasDouble(session)).toBe(false)

		-- Nor for one of another key than the prompt that is open, which stays open.
		expect(ShopSteps.buyPass(h, session, "AutoCollect").ok).toBe(true)
		h.marketplace:closePrompt(player, "DoubleCoins", true)
		expect(hasDouble(session)).toBe(false)
		expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual({ ok = false, code = "busy" })
		expect(closes).toBe(0)
	end)

	it("asks Roblox once for a close from its own Shop button", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)

		-- Any client can say it many times.
		expect(readsIn(function()
			for _ = 1, 5 do
				h.marketplace:closePrompt(player, "DoubleCoins", true)
				ServerHarness.step(h, 0.5)
			end
		end)).toBe(1)
		expect(hasDouble(session)).toBe(false)
		expect(pendingOf(player)).toBeNil()

		wait(5)
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:closePrompt(player, "DoubleCoins", true)
		expect(hasDouble(session)).toBe(true)
	end)

	it("asks nothing for a close without a purchase", function()
		h.marketplace:sell("DoubleCoins")
		local player = enter(0)

		expect(readsIn(function()
			h.marketplace:closePrompt(player, "DoubleCoins", false)
		end)).toBe(0)
	end)
end)

describe("A pass that Roblox has not confirmed", function()
	it("is pending and never owned, in this visit or the next", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		for _ = 1, 3 do
			ShopSteps.purchasePass(h, session, "DoubleCoins")
			expect(hasDouble(session)).toBe(false)
			expect(h.ctx.Pen.rateOf(session)).toBe(1)
			expect(pendingOf(player)).toEqual({ "DoubleCoins" })
			-- No second prompt of a pass that may be paid already.
			expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual({
				ok = false,
				code = "busy",
			})

			h.players:leave(player)
			player, session = ServerHarness.enter(h, A, Vector3.new(0, 3, 0))
			expect(hasDouble(session)).toBe(false)
			expect(pendingOf(player)).toBeNil()
		end
	end)
end)

describe("The reads of a pass that Roblox has not confirmed", function()
	it("start at once and go on every 2 s until Roblox confirms it", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		expect(readsIn(function()
			ShopSteps.purchasePass(h, session, "DoubleCoins")
		end)).toBe(1)
		expect(readsIn(function()
			wait(10)
		end)).toBe(5)

		h.marketplace:own(A, "DoubleCoins", true)
		wait(2)
		expect(hasDouble(session)).toBe(true)
		expect(pendingOf(player)).toBeNil()
		-- Confirmed, it goes back to the reads of any other pass.
		expect(readsIn(function()
			wait(50)
		end)).toBe(0)
	end)

	it("go back to the usual ones after 60 s", function()
		h.marketplace:sell("DoubleCoins")
		local player, session = enter(0)
		ShopSteps.purchasePass(h, session, "DoubleCoins")
		wait(61)

		expect(pendingOf(player)).toBeNil()
		expect(readsIn(function()
			wait(120)
		end)).toBe(2)

		-- One that Roblox confirms that late still arrives.
		h.marketplace:own(A, "DoubleCoins", true)
		wait(60)
		expect(hasDouble(session)).toBe(true)
	end)
end)

describe("Two passes that Roblox has not confirmed", function()
	it("share the reads of their player", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		local _, session = enter(0)
		ShopSteps.purchasePass(h, session, "DoubleCoins")
		ShopSteps.purchasePass(h, session, "AutoCollect")

		expect(readsIn(function()
			wait(20)
		end)).toBe(10)

		-- Neither keeps the other waiting.
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:own(A, "AutoCollect", true)
		wait(4)
		expect(hasDouble(session)).toBe(true)
		expect(h.ctx.Shop.hasPass(session, "AutoCollect")).toBe(true)
	end)
end)

describe("A pass that cannot be read", function()
	it("is read less often, pending or not", function()
		h.marketplace:sell("DoubleCoins")
		local _, session = enter(0)
		h.marketplace:failOwns(3)
		ShopSteps.purchasePass(h, session, "DoubleCoins")

		expect(readsIn(function()
			wait(19)
		end)).toBe(1)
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
