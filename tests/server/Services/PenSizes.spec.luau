--!strict
-- Tests for the size of the beasts of a pen (decision D96): it is saved, it changes what the beast
-- makes and sells for, and a sale never takes a beast of another size.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Saved = PenSteps.Saved

local A = 8000000001
local COMMON, RARE = "meadow_common", "meadow_rare"
local REFUSED = Result.fail("no_such_beast")
-- What a Snoozer of each size sells for: 60 s of 0.8, 1 and 1.5 coins.
local SMALL_PRICE, LARGE_PRICE = 48, 90

local h: ServerHarness.Harness

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The player of `session` captures a Snoozer of `size` in Meadow and takes it home.
local function carryHome(player: Player, session: Session, size: Beast.Size)
	PenSteps.away(h, session)
	local at = assert(h.ctx.Movement.positionOf(session), "expected a position")
	local args = { beastId = h.ctx.Beasts.spawn(COMMON, at + Vector3.new(0, 0, 2), nil, size) }
	assert(ServerHarness.act(h, session, "CaptureStart", args).ok, "expected a capture")
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	assert(ServerHarness.act(h, session, "CaptureFinish", args).ok, "expected a capture")
	PenSteps.home(h, player, session)
end

-- A full pen of 10 Snoozers whose third is Large, and a Small one that arrives and waits.
local function fullWithSmallWaiting(): (Player, Session)
	local beasts = PenSteps.beasts(10, COMMON)
	beasts[3].size = "Large"
	local player, session = PenSteps.seeded(h, A, { beasts = beasts })
	carryHome(player, session, "Small")
	return player, session
end

-- What the action `name` answers for the beast at `index`, which the client takes for one of `size`.
local function sell(
	session: Session,
	name: string,
	index: number,
	size: string?
): Context.ActionResult
	return ServerHarness.act(h, session, name, { index = index, species = COMMON, size = size })
end

describe("Pen sizes", function()
	it("keeps the size in the profile", function()
		local player, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		carryHome(player, session, "Large")
		ServerHarness.run(h, 0.2)

		local large: Saved = { species = COMMON, size = "Large" }
		local pen = { { species = COMMON } :: Saved, large }
		expect(h.ctx.Pen.entriesOf(session)).toEqual(pen)
		expect(ServerHarness.lastState(h, player, "pen")).toEqual(pen)
		h.players:leave(player)
		expect(PenSteps.saved(h, A).beasts).toEqual(pen)

		local _, again = ServerHarness.enter(h, A, Vector3.new(0, 3, -200))
		expect(h.ctx.Pen.entriesOf(again)).toEqual(pen)
	end)

	it("pays 12 coins a second for a large Snorehorn", function()
		local _, session = PenSteps.seeded(h, A, {})

		h.ctx.Pen.admit(session, { species = RARE, size = "Large" })

		expect(h.ctx.Pen.rateOf(session)).toBe(12)
	end)

	it("does not sell another size by mistake", function()
		local normal: Saved, large: Saved =
			{ species = COMMON }, { species = COMMON, size = "Large" }
		local _, session = PenSteps.seeded(h, A, { beasts = { normal, large } })

		expect(sell(session, "SellBeast", 1, "Large")).toEqual(REFUSED)
		expect(sell(session, "SellBeast", 2, nil)).toEqual(REFUSED)
		expect(sell(session, "SellBeast", 2, "Small")).toEqual(REFUSED)
		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		expect(h.ctx.Pen.entriesOf(session)).toEqual({ normal, large })

		expect(sell(session, "SellBeast", 2, "Large")).toEqual(Result.ok(LARGE_PRICE))
		expect(h.ctx.Pen.entriesOf(session)).toEqual({ normal })
	end)
end)

describe("A full pen with sizes", function()
	it("resolves a full pen by size", function()
		local player, session = fullWithSmallWaiting()
		ServerHarness.run(h, 0.2)
		local small: Saved = { species = COMMON, size = "Small" }
		expect(ServerHarness.lastState(h, player, "fullPen")).toEqual(small)

		expect(sell(session, "ResolveFullPen", 3, nil)).toEqual(REFUSED)
		expect(sell(session, "ResolveFullPen", 4, "Large")).toEqual(REFUSED)
		expect(#h.ctx.Trip.cargoOf(session)).toBe(1)

		expect(sell(session, "ResolveFullPen", 3, "Large")).toEqual(Result.ok(LARGE_PRICE))
		local pen = PenSteps.beasts(9, COMMON)
		table.insert(pen, small)
		expect(h.ctx.Pen.entriesOf(session)).toEqual(pen)
	end)

	it("sells the one that waits by its size", function()
		local _, session = fullWithSmallWaiting()

		expect(sell(session, "ResolveFullPen", 0, nil)).toEqual(REFUSED)
		expect(sell(session, "ResolveFullPen", 0, "Small")).toEqual(Result.ok(SMALL_PRICE))
		expect(h.ctx.Wallet.balanceOf(session)).toBe(SMALL_PRICE)
	end)
end)
