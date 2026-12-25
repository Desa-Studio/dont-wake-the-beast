--!strict
-- Tests for Trip, the sleep of a beast that lies asleep where its carrier left it: whoever takes it up finds
-- it as asleep as it was, within what a loose beast may have (spec 007, J2).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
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

local OWNER, FRIEND = 8000000001, 8000000002

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Lets time pass until the bar of the `index`-th beast of `session` holds `value`.
local function waitFor(session: Session, index: number, value: number)
	local bar, rate = CartSteps.bar(h, session, index), CartSteps.rate(h, session, index)
	ServerHarness.run(h, (bar - value) / rate)
end

-- The player OWNER carries a beast in their arms whose bar holds `value`.
local function carryAt(value: number): (Player, Session, string)
	local player, session = ServerHarness.enter(h, OWNER, CartSteps.spotOf(OWNER))
	local beastId = CartSteps.capture(h, session)
	waitFor(session, 1, value)
	return player, session, beastId
end

-- The player of `friend` takes up the loose beast `beastId` from where it lies.
local function takeUp(friend: Session, beastId: string)
	local beast = assert(h.ctx.Beasts.get(beastId), "expected the beast")
	expect({ beast.state, beast.awake }).toEqual({ "Loose", false })
	CartSteps.teleport(h, friend, beast.position + Vector3.new(2, 2, 0))
	local args = { beastId = beastId }
	assert(ServerHarness.act(h, friend, "CaptureStart", args).ok, "expected a capture")
	h.clock:advance(Config.LooseHoldSeconds)
	assert(ServerHarness.act(h, friend, "CaptureFinish", args).ok, "expected a capture")
end

local function newFriend(): Session
	local _, friend = ServerHarness.enter(h, FRIEND, CartSteps.spotOf(FRIEND))
	return friend
end

describe("Trip, the sleep a beast keeps", function()
	it.each({
		{ had = 8, has = 20 },
		{ had = 20, has = 20 },
		{ had = 35, has = 35 },
		{ had = 50, has = 50 },
		{ had = 80, has = 50 },
	})("one left with $had is taken up with $has", function(case: { had: number, has: number })
		local player, _, beastId = carryAt(case.had)
		ServerHarness.die(h, player)
		local friend = newFriend()
		takeUp(friend, beastId)
		expect(CartSteps.bar(h, friend, 1)).toBeCloseTo(case.has, 1)
	end)

	it("is the same when its carrier leaves the server", function()
		local player, _, beastId = carryAt(35)
		h.players:leave(player)
		local friend = newFriend()
		takeUp(friend, beastId)
		expect(CartSteps.bar(h, friend, 1)).toBeCloseTo(35, 1)
	end)

	it("is the same when its carrier has a new character", function()
		local player, _, beastId = carryAt(35)
		h.players:spawn(player)
		local friend = newFriend()
		takeUp(friend, beastId)
		expect(CartSteps.bar(h, friend, 1)).toBeCloseTo(35, 1)
	end)

	it("does not run out while it lies on the ground", function()
		local player, _, beastId = carryAt(35)
		ServerHarness.die(h, player)
		ServerHarness.run(h, Config.LooseSeconds - Config.LooseHoldSeconds - 1)
		local friend = newFriend()
		takeUp(friend, beastId)
		expect(CartSteps.bar(h, friend, 1)).toBeCloseTo(35, 1)
	end)
end)

describe("Trip, the sleep the beasts of a cart keep", function()
	it("is that of each one", function()
		local player, session = CartSteps.enter(h, OWNER)
		local first = CartSteps.capture(h, session)
		waitFor(session, 1, 60)
		local second = CartSteps.capture(h, session)
		waitFor(session, 1, 25)
		local rest = CartSteps.bar(h, session, 2)
		expect(rest > 50).toBe(true)
		waitFor(session, 2, 45)
		local least = CartSteps.bar(h, session, 1)
		expect(least > 0).toBe(true)
		ServerHarness.die(h, player)

		local _, friend = CartSteps.enter(h, FRIEND)
		takeUp(friend, first)
		expect(CartSteps.bar(h, friend, 1)).toBeCloseTo(math.max(20, least), 1)
		takeUp(friend, second)
		expect(CartSteps.bar(h, friend, 2)).toBeCloseTo(45, 1)
	end)
end)
