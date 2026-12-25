--!strict
-- Tests for the bubbles of Treadmill (spec 009, line E): who trains may pop one every Every seconds for a
-- little Speed. The server says which one there is and what it gives; whoever pops none loses nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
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
local ON_TREADMILL = Vector3.new(-161, 3, 12)
local EVERY = Treadmill.Bubbles.Every
local RATE = Treadmill.Levels[1].SpeedPerSecond
local GAIN = math.floor(RATE * EVERY * Treadmill.Bubbles.Share)
local GOLDEN = Treadmill.Bubbles.GoldenEvery
local GOLDEN_GAIN = math.floor(RATE * EVERY * Treadmill.Bubbles.GoldenShare)
-- Past the start of a bubble, clear of the step of the harness.
local PAST = 0.5
local SEND_SECONDS = 0.1
local REFUSED = { ok = false, code = "not_ready" }

local h: ServerHarness.Harness
local player: Player
local session: Session

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	h.store:seed(PenSteps.keyOf(A), PenSteps.profile({ coins = Treadmill.Levels[1].DrinkPrice }))
	player, session = ServerHarness.enter(h, A, ON_TREADMILL)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function mount()
	ServerHarness.act(h, session, "TreadmillMount", {})
end

local function dismount()
	ServerHarness.act(h, session, "TreadmillDismount", {})
end

local function pop(bubble: number): Context.ActionResult
	return ServerHarness.act(h, session, "PopBubble", { bubble = bubble })
end

-- The Speed once off the treadmill, credited to the last moment.
local function finalSpeed(): number
	dismount()
	return h.ctx.Treadmill.speedOf(session)
end

describe("PopBubble", function()
	it("gives its Speed on top of the training, which goes on", function()
		mount()
		ServerHarness.run(h, EVERY + PAST)

		expect(pop(1)).toEqual({ ok = true, value = GAIN })
		expect(h.ctx.Treadmill.isTraining(session)).toBe(true)
		ServerHarness.run(h, 2)

		expect(finalSpeed()).toBeCloseTo(RATE * (EVERY + PAST + 2) + GAIN)
	end)

	it("pays each bubble once, however many times it is asked for", function()
		mount()
		ServerHarness.run(h, EVERY + PAST)
		pop(1)
		for _ = 1, 5 do
			expect(pop(1).ok).toBe(false)
		end

		expect(finalSpeed()).toBeCloseTo(RATE * (EVERY + PAST) + GAIN)
	end)

	it("refuses one that is not out: early, late, or of nobody who trains", function()
		expect(pop(1)).toEqual(REFUSED)
		mount()
		ServerHarness.run(h, PAST)
		expect(pop(1)).toEqual(REFUSED)
		ServerHarness.run(h, 2 * EVERY)
		expect(pop(1)).toEqual(REFUSED)
		ServerHarness.run(h, 2)
		expect(pop(3)).toEqual(REFUSED)
		expect(pop(2).ok).toBe(true)
	end)
end)

describe("PopBubble in the long run", function()
	it("speeds up the training by 15 % at most, popping every one", function()
		mount()
		ServerHarness.run(h, PAST)
		for bubble = 1, 10 do
			ServerHarness.run(h, EVERY)
			expect(pop(bubble).ok).toBe(true)
		end
		local trained = RATE * (10 * EVERY + PAST)
		local speed = finalSpeed()

		expect(speed).toBeGreaterThan(1.1 * trained)
		expect(speed).toBeLessThanOrEqual(1.15 * trained)
	end)

	it("pays more for the golden one", function()
		mount()
		ServerHarness.run(h, GOLDEN * EVERY + PAST)
		expect(pop(GOLDEN)).toEqual({ ok = true, value = GOLDEN_GAIN })
		expect(GOLDEN_GAIN).toBeGreaterThan(2 * GAIN)
	end)

	it("starts over for who gets off and on, so that gives none sooner", function()
		mount()
		ServerHarness.run(h, EVERY + PAST)
		pop(1)
		dismount()
		mount()
		ServerHarness.run(h, PAST)
		expect(pop(1)).toEqual(REFUSED)
		ServerHarness.run(h, EVERY)
		expect(pop(1).ok).toBe(true)
	end)

	it("tells the client since when they come out, until the player gets off", function()
		local at = h.clock:now()
		mount()
		ServerHarness.step(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, player, "bubblesFrom")).toBeCloseTo(at)
		dismount()
		ServerHarness.step(h, SEND_SECONDS)
		expect(ServerHarness.lastState(h, player, "bubblesFrom")).toBeNil()
	end)
end)

describe("PopBubble with an Energy Drink", function()
	it("gives twice as much, as the treadmill does", function()
		ServerHarness.act(h, session, "BuyEnergyDrink", {})
		mount()
		ServerHarness.run(h, EVERY + PAST)

		expect(pop(1)).toEqual({
			ok = true,
			value = 2 * GAIN,
		})
	end)
end)

describe("The word on the bubble of who never popped one", function()
	local function tip(): unknown
		ServerHarness.step(h, SEND_SECONDS)
		return ServerHarness.lastState(h, player, "bubbleTip")
	end

	local function metBubble(): unknown
		return assert(session.profile, "expected a profile").metBubble
	end

	it("is asked for each time they train, until the first one they pop in their life", function()
		mount()
		expect(tip()).toBe(true)
		dismount()
		mount()
		ServerHarness.run(h, EVERY + PAST)
		expect(tip()).toBe(true)
		expect(metBubble()).toBeNil()

		pop(1)
		expect(metBubble()).toBe(true)
		expect(tip()).toBeNil()
		dismount()
		mount()
		expect(tip()).toBeNil()
	end)

	it("stays with who asks for one that is not out", function()
		mount()
		pop(1)
		expect(metBubble()).toBeNil()
		expect(tip()).toBe(true)
	end)
end)
