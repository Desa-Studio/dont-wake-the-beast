--!strict
-- Tests for Trip, which beast of a cart a Calm raises: the one that wakes up first, as the bars say, and not the one
-- with the lowest bar (spec 012, BH).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local TripEndConfig = require(ReplicatedStorage.Shared.Config.TripEnd)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A, B = 8000000001, 8000000002
-- One that sleeps long and one that does not.
local SLOW, QUICK = "meadow_common", "meadow_epic"

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The seconds the bar `index` of `session` has left.
local function left(session: Session, index: number): number
	return CartSteps.bar(h, session, index) / h.ctx.Trip.metersOf(session)[index].rate
end

-- A player with SLOW and QUICK in the cart, the second with `seconds` left: the bar of the first is lower, and lasts
-- longer.
local function loaded(seconds: number): (Player, Session)
	local player, session = CartSteps.enter(h, A)
	CartSteps.capture(h, session, SLOW)
	ServerHarness.run(h, 18)
	CartSteps.capture(h, session, QUICK)
	ServerHarness.run(h, left(session, 2) - seconds)
	expect(CartSteps.bar(h, session, 1) < CartSteps.bar(h, session, 2)).toBe(true)
	expect(left(session, 1) > left(session, 2)).toBe(true)
	return player, session
end

-- How much each bar of `session` went up while `who` calmed them.
local function raised(who: Session, session: Session, target: number?): { number }
	local before = { CartSteps.bar(h, session, 1), CartSteps.bar(h, session, 2) }
	expect(ServerHarness.act(h, who, "CalmStart", { targetUserId = target }).ok).toBe(true)
	ServerHarness.run(h, TripConfig.CalmSeconds + 0.2)
	local gains = {}
	for index, value in before do
		-- What it lost after the Calm, in a check at most, is not a gain.
		table.insert(
			gains,
			math.max(0, math.round((CartSteps.bar(h, session, index) - value) / 5) * 5)
		)
	end
	return gains
end

describe("A Calm with two beasts in the cart", function()
	it("raises the one that wakes up first", function()
		local _, session = loaded(8)
		expect(raised(session, session)).toEqual({ 0, TripConfig.CalmGain })
	end)

	it("does the same when another player helps", function()
		local _, session = loaded(8)
		local _, helper = CartSteps.enter(h, B)
		CartSteps.teleport(h, helper, CartSteps.spotOf(A) + Vector3.new(3, 0, 0))
		expect(raised(helper, session, A)).toEqual({ 0, TripConfig.CalmGain })
	end)

	it("says that it was saved by the seconds of that one", function()
		local player, session = loaded(TripEndConfig.CloseSeconds - 1)
		expect(left(session, 1) > TripEndConfig.CloseSeconds).toBe(true)
		raised(session, session)
		local kinds = {}
		for _, notice in h.notices[player] or {} do
			table.insert(kinds, (notice :: any).kind)
		end
		expect(table.find(kinds, "saved") ~= nil).toBe(true)
	end)

	it("raises the lowest while neither is about to wake up", function()
		local _, session = loaded(14)
		expect(raised(session, session)).toEqual({ TripConfig.CalmGain, 0 })
	end)

	it("leaves alone the one that does not get to wake up, though its bar is the lowest", function()
		local _, session = CartSteps.enter(h, A)
		local kept = CartSteps.capture(h, session, SLOW)
		h.ctx.Trip.setEscapeProtection(session, kept)
		ServerHarness.run(h, 60)
		CartSteps.capture(h, session, QUICK)
		ServerHarness.run(h, left(session, 2) - 8)
		expect(CartSteps.bar(h, session, 1)).toBe(TripConfig.ProtectedSleep)
		expect(raised(session, session)).toEqual({ 0, TripConfig.CalmGain })
	end)
end)

describe("A Calm when the bars do not say what holds them", function()
	it("raises the lowest while all sleep deep, when none counts its seconds", function()
		local _, session = loaded(8)
		h.ctx.Trip.hold(session, "giant", true)
		expect(raised(session, session)).toEqual({ TripConfig.CalmGain, 0 })
	end)

	it("raises the one whose seconds the bar said during a help without a word", function()
		local MeterViews = require(ServerScriptService.Server.Services.Trip.MeterViews)
		local function bar(id: string, value: number, rate: number)
			local state = { value = value, at = 0, rate = 0 }
			return {
				id = id,
				species = SLOW,
				state = state,
				baseRate = rate,
				mood = "Asleep" :: any,
			}
		end
		local bars = { bar("slow", 9, 0.7), bar("quick", 36, 3.2) }
		expect((MeterViews :: any).calmed(bars, 1, 0, 0).id).toBe("slow")
		expect((MeterViews :: any).calmed(bars, 1, 2, 0).id).toBe("quick")
	end)
end)
