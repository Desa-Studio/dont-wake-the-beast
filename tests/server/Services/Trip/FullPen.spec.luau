--!strict
-- Tests for Trip with a full pen (decision D66): the beast that does not fit waits in the arms,
-- in the own delivery zone, until the player sells it or sells a beast of the pen for it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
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
local COMMON = "meadow_common"
local UNCOMMON = "meadow_uncommon"
-- What selling a Common and an Uncommon pays: 60 s of what each makes.
local COMMON_PRICE, UNCOMMON_PRICE = 60, 180

local h: ServerHarness.Harness
local Pen: Context.PenService
local Trip: Context.TripService
local ended: { TripTypes.EndReason }

-- A full pen of 10: nine Commons and, third, an Uncommon.
local function fullPen(): { PenSteps.Saved }
	local beasts = PenSteps.beasts(9, COMMON)
	local uncommon: PenSteps.Saved = { species = UNCOMMON }
	table.insert(beasts, 3, uncommon)
	return beasts
end

-- A player with `beasts` in the pen who carries a new Common into the own delivery zone.
local function arrive(beasts: { PenSteps.Saved }): (Player, Session, string)
	local player, session = PenSteps.seeded(h, A, { beasts = beasts })
	return player, session, PenSteps.carryHome(h, player, session)
end

local function resolve(session: Session, index: number, species: string): Context.ActionResult
	return ServerHarness.act(h, session, "ResolveFullPen", { index = index, species = species })
end

-- The sleep bar of the one beast the player of `session` carries, now.
local function bar(session: Session): number
	local view = assert(Trip.metersOf(session)[1], "expected a carried beast")
	return SleepRules.meterAt({ value = view.value, at = view.at, rate = view.rate }, h.clock:now())
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Pen, Trip = h.ctx.Pen, h.ctx.Trip
	ended = {}
	Trip.TripEnded:Connect(function(_session: Session, reason: TripTypes.EndReason)
		table.insert(ended, reason)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip with a full pen", function()
	it("with a full pen the arriving beast waits in the arms with its bar stopped", function()
		local player, session, beastId = arrive(PenSteps.beasts(10, COMMON))
		local before = bar(session)

		ServerHarness.run(h, 10)

		expect(ServerHarness.lastState(h, player, "fullPen")).toEqual({ species = COMMON })
		expect(Trip.cargoOf(session)).toEqual({ beastId })
		expect(bar(session)).toBe(before)
		expect(#Pen.entriesOf(session)).toBe(10)
	end)

	it("ResolveFullPen 0 sells the arriving beast and ends the trip as delivered", function()
		local player, session = arrive(PenSteps.beasts(10, COMMON))

		local result = resolve(session, 0, COMMON)
		ServerHarness.run(h, 0.2)

		expect(result).toEqual({ ok = true, value = COMMON_PRICE })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(COMMON_PRICE)
		expect({ Trip.cargoOf(session), #Pen.entriesOf(session), ended }).toEqual({
			{},
			10,
			{ "delivered" },
		})
		expect(ServerHarness.lastState(h, player, "fullPen")).toBeNil()
	end)

	it("ResolveFullPen 3 sells that pen beast and lets the arriving one in", function()
		local _, session = arrive(fullPen())

		local result = resolve(session, 3, UNCOMMON)

		expect(result).toEqual({ ok = true, value = UNCOMMON_PRICE })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(UNCOMMON_PRICE)
		expect(Pen.entriesOf(session)).toEqual(PenSteps.beasts(10, COMMON))
		expect({ Trip.cargoOf(session), ended }).toEqual({ {}, { "delivered" } })
	end)
end)

describe("Trip with a full pen and the pen panel", function()
	it("selling a pen beast from the panel lets the waiting one in at the next check", function()
		local player, session = arrive(fullPen())

		ServerHarness.act(h, session, "SellBeast", { index = 3, species = UNCOMMON })
		ServerHarness.run(h, 0.2)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(UNCOMMON_PRICE)
		expect(Pen.entriesOf(session)).toEqual(PenSteps.beasts(10, COMMON))
		expect(Trip.cargoOf(session)).toEqual({})
		expect(ServerHarness.lastState(h, player, "fullPen")).toBeNil()
	end)
end)

describe("ResolveFullPen refusals", function()
	it("a waiting beast that was cancelled leaves nothing to resolve", function()
		local _, session = arrive(PenSteps.beasts(10, COMMON))
		Trip.cancel(session)

		expect(resolve(session, 0, COMMON)).toEqual({ ok = false, code = "nothing_waiting" })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
	end)

	it("refuses ResolveFullPen outside the own delivery zone with too_far (E09)", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(10, COMMON) })
		PenSteps.carry(h, player, session)

		expect(resolve(session, 0, COMMON)).toEqual({ ok = false, code = "too_far" })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
	end)

	it("refuses ResolveFullPen with nothing waiting with nothing_waiting", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(10, COMMON) })
		PenSteps.home(h, player, session)

		expect(resolve(session, 1, COMMON)).toEqual({ ok = false, code = "nothing_waiting" })
		expect(#Pen.entriesOf(session)).toBe(10)
	end)
end)

describe("Trip with a full pen, beyond the zone", function()
	it("leaving the zone clears fullPen and the bar falls again", function()
		local player, session = arrive(PenSteps.beasts(10, COMMON))
		local before = bar(session)

		PenSteps.away(h, session)
		ServerHarness.run(h, 1)

		expect(ServerHarness.lastState(h, player, "fullPen")).toBeNil()
		expect(bar(session) < before).toBe(true)
	end)

	it("a player who leaves with a beast waiting drops it loose and sells nothing", function()
		local player, session, beastId = arrive(PenSteps.beasts(10, COMMON))

		h.players:leave(player)

		local beast = assert(h.ctx.Beasts.get(beastId), "expected the beast")
		expect(beast.state).toBe("Loose")
		local saved = PenSteps.saved(h, A)
		expect({ saved.coins, #saved.beasts }).toEqual({ 0, 10 })
		expect(session.state).toBe("closing")
	end)

	it("ResolveFullPen twice with one opId changes coins and pen once", function()
		local _, session = arrive(fullPen())

		local args = { index = 3, species = UNCOMMON }
		local first, second = PenSteps.dispatchTwice(h, session, "ResolveFullPen", args)

		expect(second).toEqual(first)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(UNCOMMON_PRICE)
		expect(#Pen.entriesOf(session)).toBe(10)
	end)

	it(
		"with 12 beasts in a pen of 10, selling a pen beast for the arriving one is still_full and changes nothing",
		function()
			local _, session, beastId = arrive(PenSteps.beasts(12, COMMON))

			expect(resolve(session, 1, COMMON)).toEqual({ ok = false, code = "still_full" })
			expect({ #Pen.entriesOf(session), h.ctx.Wallet.balanceOf(session) }).toEqual({ 12, 0 })
			expect(Trip.cargoOf(session)).toEqual({ beastId })

			expect(resolve(session, 0, COMMON)).toEqual({ ok = true, value = COMMON_PRICE })
			expect(#Pen.entriesOf(session)).toBe(12)
		end
	)
end)

-- The store ended the profile session and the player has not left yet (decision D68): what
-- Persistence does after its kick, which the fake players answer by leaving at once.
local function endProfileSession(session: Session)
	h.ctx.PlayerSession.markEnded(session)
	expect(session.state).toBe("closing")
end

describe("Trip and Pen once the profile session ended", function()
	it(
		"a session the store ended neither delivers nor holds the bars in the delivery zone",
		function()
			local player, session = PenSteps.seeded(h, A, {})
			local beastId = PenSteps.carry(h, player, session)
			endProfileSession(session)

			PenSteps.home(h, player, session)
			local before = bar(session)
			ServerHarness.run(h, 1)

			expect(Trip.cargoOf(session)).toEqual({ beastId })
			expect(#assert(session.profile, "expected the profile").beasts).toBe(0)
			expect(bar(session) < before).toBe(true)
		end
	)

	it("a session the store ended collects nothing on the plate and sells nothing", function()
		local fields = { beasts = PenSteps.beasts(1, COMMON), uncollected = 50 }
		local player, session = PenSteps.seeded(h, A, fields)
		endProfileSession(session)

		PenSteps.onPlate(h, player)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		expect(Pen.sell(session, 1, { species = COMMON })).toEqual({
			ok = false,
			code = "not_ready",
		})
		expect(#assert(session.profile, "expected the profile").beasts).toBe(1)
	end)
end)
