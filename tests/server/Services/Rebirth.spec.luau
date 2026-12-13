--!strict
-- Tests for Rebirth (decision D73): a rebirth asks each owner for its part in one block without
-- yields (Wallet, Upgrades, Treadmill, Pen), counts the rebirth, fires Rebirthed and saves; the
-- profile ends as RebirthRules.apply says. A refusal, a repeat or a failure halfway changes nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local RebirthConfig = require(ReplicatedStorage.Shared.Config.Rebirth)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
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

local A = 8000000001
-- Enough time for the rate limit of Rebirth to give one more request.
local RATE_REFILL_SECONDS = 2.5

local h: ServerHarness.Harness
-- Every Rebirthed, as the session and the rebirths it reported.
local rebirthed: { { session: Session, rebirths: number } }
-- How many times UpgradeBought fired.
local upgradesBought: number

local profileOf = RebirthSteps.profileOf

-- Lets the rate limit of Rebirth give one more request, sends Rebirth, expects `code`, and checks
-- that the profile and the saves did not change. The profile is read before any time passes: the
-- pen's checkpoint rewrites its coins with time.
local function expectRefused(session: Session, code: string)
	ServerHarness.run(h, RATE_REFILL_SECONDS)
	local before = RebirthSteps.copy(profileOf(session))
	local saves = RebirthSteps.saves(h, session.userId)

	expect(ServerHarness.act(h, session, "Rebirth", {})).toEqual({ ok = false, code = code })

	expect(profileOf(session)).toEqual(before)
	expect(RebirthSteps.saves(h, session.userId)).toBe(saves)
	expect(#rebirthed).toBe(0)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	rebirthed = {}
	upgradesBought = 0
	h.ctx.Rebirth.Rebirthed:Connect(function(session: Session, rebirths: number)
		table.insert(rebirthed, { session = session, rebirths = rebirths })
	end)
	h.ctx.Upgrades.UpgradeBought:Connect(function()
		upgradesBought += 1
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Rebirth", function()
	it("rebirths in one block: the profile ends as RebirthRules.apply says (E14)", function()
		local player, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		local before = RebirthSteps.copy(profileOf(session))
		local now = h.wallNow()
		local saves = RebirthSteps.saves(h, A)

		local result = ServerHarness.act(h, session, "Rebirth", {})
		local after = RebirthSteps.copy(profileOf(session))
		ServerHarness.step(h, 0.1)

		expect(result).toEqual({ ok = true, value = 1 })
		expect(after).toEqual(RebirthRules.apply(before, now))
		expect(ServerHarness.lastState(h, player, "coins")).toBe(0)
		expect(ServerHarness.lastState(h, player, "speed")).toBe(0)
		expect(ServerHarness.lastState(h, player, "upgrades")).toEqual({
			Pen = 2,
			Feeder = 0,
			CalmKit = 0,
			SoftGrip = 0,
			Cage = 0,
			Suspension = 0,
		})
		local uncollected = PenSteps.uncollected(h, player)
		expect(uncollected.value).toBe(0)
		expect(ServerHarness.lastState(h, player, "rebirths")).toBe(1)
		expect(ServerHarness.lastState(h, player, "carts")).toBe(0)
		expect(h.ctx.Treadmill.levelOf(session)).toBe(1)
		expect(#rebirthed).toBe(1)
		expect(rebirthed[1].session).toBe(session)
		expect(rebirthed[1].rebirths).toBe(1)
		expect(upgradesBought).toBe(0)
		expect(RebirthSteps.saves(h, A)).toBe(saves + 1)
	end)
end)

describe("Rebirth refused", function()
	it(
		"refuses without the Speed or the coins, carrying or training, and changes nothing",
		function()
			local player, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h, { speed = 1999 }))
			expectRefused(session, "needs_speed")

			profileOf(session).speed = 2000
			profileOf(session).coins = 19999
			expectRefused(session, "needs_coins")

			profileOf(session).coins = 20000
			expect(ServerHarness.act(h, session, "TreadmillMount", {}).ok).toBe(true)
			expectRefused(session, "training")
			ServerHarness.act(h, session, "TreadmillDismount", {})
			profileOf(session).speed = 2000

			PenSteps.carry(h, player, session)
			expectRefused(session, "carrying")
		end
	)

	it("refuses once every rebirth is done", function()
		local last = RebirthConfig.Steps[#RebirthConfig.Steps]
		local fields = { rebirths = #RebirthConfig.Steps, speed = last.Speed, coins = last.Coins }
		local _, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h, fields))

		expectRefused(session, "max_rebirths")
	end)

	it("changes nothing when a part of the rebirth would throw halfway", function()
		local _, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))
		-- A beast the rules do not know (the load refuses one; a bug could still put it there): the
		-- pen's new rate throws, and the pen resets after the payment.
		table.insert(profileOf(session).beasts, { species = "no_such_species" })

		expectRefused(session, "server_error")
	end)
end)

describe("Rebirth again", function()
	it("rebirths once for a repeated opId and refuses a second request with needs_speed", function()
		local _, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h))

		h.operations += 1
		local opId = `op-{h.operations}`
		local first = h.ctx.NetRouter.dispatch(session, "Rebirth", {}, opId)
		local afterFirst = RebirthSteps.copy(profileOf(session))
		local saves = RebirthSteps.saves(h, A)
		-- Two quick requests: the second one, with its own opId, finds the Speed already at 0.
		local second = ServerHarness.act(h, session, "Rebirth", {})
		ServerHarness.run(h, RATE_REFILL_SECONDS)
		local repeated = h.ctx.NetRouter.dispatch(session, "Rebirth", {}, opId)

		expect(first).toEqual({ ok = true, value = 1 })
		expect(second).toEqual({ ok = false, code = "needs_speed" })
		expect(repeated).toEqual(first)
		expect(profileOf(session).rebirths).toBe(1)
		expect(#rebirthed).toBe(1)
		expect(RebirthSteps.saves(h, A)).toBe(saves)
		-- Only the pen's coins move with time; the rest is as the first rebirth left it.
		local now = RebirthSteps.copy(profileOf(session))
		now.uncollected, now.settledAt = afterFirst.uncollected, afterFirst.settledAt
		expect(now).toEqual(afterFirst)
	end)

	it("gives the first cart on the second rebirth (E15)", function()
		local fields = { rebirths = 1, speed = 9000, coins = 150000 }
		local player, session = RebirthSteps.enter(h, A, RebirthSteps.e14(h, fields))
		expect(ServerHarness.lastState(h, player, "rebirths")).toBe(1)
		expect(ServerHarness.lastState(h, player, "carts")).toBe(0)

		expect(RebirthSteps.act(h, session, "Rebirth")).toEqual({ ok = true, value = 2 })

		expect(ServerHarness.lastState(h, player, "carts")).toBe(1)
		expect(h.ctx.Rebirth.cartsOf(session)).toBe(1)
		expect(h.ctx.Rebirth.rebirthsOf(session)).toBe(2)
	end)
end)
