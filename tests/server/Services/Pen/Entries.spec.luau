--!strict
-- Tests for Pen, entries: the beasts that go into a pen, what they make, and the coins on it that
-- a player who leaves or a server that closes keeps (decision D63).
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

local A, B = 8000000001, 8000000002
local COMMON = "meadow_common"
local HOUR = 3600

local h: ServerHarness.Harness
local Pen: Context.PenService
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

local function boot()
	h = ServerHarness.boot()
	Pen = h.ctx.Pen
	Log = require(ReplicatedStorage.Shared.Infra.Log)
end

-- A second server, with what the first one saved for `userId`, where `seconds` passed since.
local function reboot(userId: number, seconds: number)
	local saved = PenSteps.saved(h, userId)
	ServerHarness.destroy(h)
	jest.resetModules()
	boot()
	h.clock:advance(saved.settledAt + seconds - h.wallNow())
	h.store:seed(PenSteps.keyOf(userId), saved)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Pen entries", function()
	it("a delivered beast goes into the pen and the pen makes its coins per second", function()
		local player, session = PenSteps.seeded(h, A, {})

		PenSteps.carryHome(h, player, session)

		expect(Pen.entriesOf(session)).toEqual({ { species = COMMON } })
		expect(Pen.rateOf(session)).toBe(1)
		ServerHarness.run(h, 0.2)
		expect(PenSteps.uncollected(h, player).rate).toBe(1)
	end)

	it("publishes the pen when the session gets ready, not only on a delivery", function()
		local player = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(2, COMMON) })

		expect(ServerHarness.lastState(h, player, "pen")).toEqual(PenSteps.beasts(2, COMMON))
	end)

	it("a pen loaded above its capacity keeps every beast and refuses the next one", function()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(12, COMMON) })

		expect(#Pen.entriesOf(session)).toBe(12)
		expect(Pen.admit(session, { species = COMMON })).toBe(false)
		expect(#Pen.entriesOf(session)).toBe(12)
	end)
end)

describe("Pen.countOf", function()
	it("counts a pen without copying it", function()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(12, COMMON) })
		local profile = assert(session.profile, "expected a profile")
		-- Whoever goes over the beasts, as a copy does, throws.
		setmetatable(profile.beasts :: any, {
			__iter = function()
				error("the pen was gone over")
			end,
		})

		expect(Pen.countOf(session)).toBe(12)
	end)

	it("is 0 while the profile is not loaded", function()
		local player = h.players:join(B)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")

		expect(Pen.countOf(session)).toBe(0)
	end)
end)

describe("Pen coins that outlive the session", function()
	it("settles when the player leaves, so the saved pair keeps every coin", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		ServerHarness.run(h, 30)
		local accrued = EconomyRules.accrued(Pen.uncollectedOf(session), h.clock:now())

		h.players:leave(player)

		local saved = PenSteps.saved(h, A)
		expect(saved.settledAt).toBe(h.wallNow())
		expect(saved.uncollected).toBeCloseTo(accrued)
	end)

	it("a server that closes keeps the uncollected coins and not the cargo", function()
		local player, session = PenSteps.seeded(h, A, {})
		PenSteps.carryHome(h, player, session)
		PenSteps.carry(h, player, session)
		ServerHarness.run(h, 100)
		local atClose = EconomyRules.accrued(Pen.uncollectedOf(session), h.clock:now())
		h.store:close()
		local saved = PenSteps.saved(h, A)
		-- The checkpoint keeps the pair at most CheckpointSeconds behind, at 1 coin a second.
		expect(saved.uncollected >= atClose - 60).toBe(true)

		reboot(A, 100)
		local back = PenSteps.seeded(h, A, saved)

		expect(PenSteps.uncollected(h, back).value).toBeCloseTo(saved.uncollected + 100)
		expect(#Pen.entriesOf(assert(h.ctx.PlayerSession.get(back)))).toBe(1)
	end)

	it("3 hours online and a server close keep the 3 hours", function()
		PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON), settledAt = h.wallNow() })

		ServerHarness.step(h, 3 * HOUR)
		h.store:close()

		expect(PenSteps.saved(h, A).uncollected >= 3 * HOUR - 60).toBe(true)
	end)
end)

describe("Pen loop", function()
	it("a pen loop that throws for one player still collects for the others", function()
		local broken, session = PenSteps.seeded(h, A, { uncollected = 50, settledAt = h.wallNow() })
		local player, other = PenSteps.seeded(h, B, { uncollected = 50, settledAt = h.wallNow() })
		-- A species nobody knows makes the rate of that pen throw.
		local profile = assert(session.profile, "expected the profile")
		table.insert(profile.beasts, { species = "no_such_species" })
		PenSteps.toPlate(h, broken)

		PenSteps.onPlate(h, player)

		expect(h.ctx.Wallet.balanceOf(other)).toBe(50)
		expect(Log.counter("Pen", "tick_failed")).toBe(1)
	end)
end)

describe("Pen sale", function()
	it("SellBeast pays 60 s of the beast's coins, removes it and saves", function()
		local beasts = PenSteps.beasts(1, "meadow_rare", "Crystal")
		local fields = { beasts = beasts, coins = 100, settledAt = h.wallNow() }
		local _, session = PenSteps.seeded(h, A, fields)
		local stored = assert(h.store:active(PenSteps.keyOf(A)), "expected an open profile")
		local saves = stored.saves

		local args = { index = 1, species = "meadow_rare", mutation = "Crystal" }
		local result = ServerHarness.act(h, session, "SellBeast", args)

		-- The answer is the price; the balance had 100 before.
		expect(result).toEqual({ ok = true, value = 1920 })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(2020)
		expect(Pen.entriesOf(session)).toEqual({})
		expect(stored.saves).toBe(saves + 1)
	end)

	it("refuses a sale whose index no longer holds that beast with no_such_beast", function()
		local beasts = { { species = COMMON }, { species = COMMON, mutation = "Golden" } }
		local _, session = PenSteps.seeded(h, A, { beasts = beasts })

		local wrongMutation = { index = 1, species = COMMON, mutation = "Golden" }
		local pastTheEnd = { index = 3, species = COMMON }

		expect(ServerHarness.act(h, session, "SellBeast", wrongMutation)).toEqual({
			ok = false,
			code = "no_such_beast",
		})
		expect(ServerHarness.act(h, session, "SellBeast", pastTheEnd)).toEqual({
			ok = false,
			code = "no_such_beast",
		})
		expect(#Pen.entriesOf(session)).toBe(2)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
	end)

	it("the same SellBeast twice with one opId sells once", function()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(2, COMMON) })

		local args = { index = 1, species = COMMON }
		local first, second = PenSteps.dispatchTwice(h, session, "SellBeast", args)

		expect(second).toEqual(first)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(60)
		expect(#Pen.entriesOf(session)).toBe(1)
	end)
end)

describe("Pen sale that fails", function()
	it("a sale that cannot settle the pen pays nothing and keeps the beast", function()
		-- A species nobody knows makes the rate of the pen left after the sale throw.
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		local profile = assert(session.profile, "expected the profile")
		table.insert(profile.beasts, { species = "no_such_species", mutation = nil })

		local result = ServerHarness.act(h, session, "SellBeast", { index = 1, species = COMMON })

		expect(result).toEqual({ ok = false, code = "server_error" })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		expect(#Pen.entriesOf(session)).toBe(2)
	end)
end)

describe("A pen whose coins cannot be worked out", function()
	it("takes no beast, however often it is offered", function()
		local _, session = PenSteps.seeded(h, A, {})
		local factor = jest.spyOn(h.ctx.Shop, "coinsFactor").mockImplementation(function()
			error("a factor that breaks")
		end)
		for _ = 1, 3 do
			local ok = pcall(Pen.admit, session, { species = COMMON })
			expect(ok).toBe(false)
		end
		factor.mockRestore()

		expect(Pen.countOf(session)).toBe(0)
	end)
end)
