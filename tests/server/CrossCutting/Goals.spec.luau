--!strict
-- Tests for Goals (spec 006): what the client is told once the tutorial is over, and the coins of each
-- goal, which the server pays once, in order and only when it is met.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GoalsConfig = require(ReplicatedStorage.Shared.Config.Goals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 7301
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
local WRONG = { ok = false, code = "wrong_goal" }

local h: ServerHarness.Harness

local function boot()
	jest.resetModules()
	h = ServerHarness.boot()
end

beforeEach(boot)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- How many goals the client of `player` was told they did; nil before the first message.
local function told(player: Player): unknown
	ServerHarness.step(h, SEND_SECONDS)
	return ServerHarness.lastState(h, player, "goals")
end

local function claim(session: Session, goal: number): unknown
	return ServerHarness.act(h, session, "ClaimGoal", { goal = goal })
end

describe("Goals", function()
	it("tells the client nothing in the tutorial, and starts as its last step is done", function()
		local player, session = PenSteps.seeded(h, USER_ID, { tutorialStep = 6, coins = 1000 })
		expect(told(player)).toBeNil()

		TutorialSteps.upgrade(h, session)

		expect(h.ctx.Tutorial.stepOf(session)).toBe(7)
		expect(told(player)).toBe(0)
	end)

	it("tells who comes back where they left it", function()
		local player = PenSteps.seeded(h, USER_ID, { goalsDone = 4 })

		expect(told(player)).toBe(4)
	end)
end)

describe("ClaimGoal", function()
	it("pays a goal that is met, moves on and saves", function()
		local player, session =
			PenSteps.seeded(h, USER_ID, { beasts = PenSteps.beasts(5, "meadow_common") })
		local saveSoon = jest.spyOn(h.ctx.Persistence, "saveSoon")

		-- Five Commons make 5 per second: 60 in twelve seconds.
		expect(claim(session, 1)).toEqual({ ok = true, value = 60 })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(60)
		expect(told(player)).toBe(1)
		expect(saveSoon).toHaveBeenCalledTimes(1)
	end)

	it("pays what the player already had when its turn came", function()
		local _, session =
			PenSteps.seeded(h, USER_ID, { speed = 450, goalsDone = 1, goalTally = tripsDone() })

		expect(claim(session, 2)).toEqual({ ok = true, value = GoalsConfig.RewardMin })
	end)

	it("does not take the next goal, met too, with a second press for the first", function()
		local beasts = PenSteps.beasts(5, "meadow_common")
		local _, session = PenSteps.seeded(h, USER_ID, { beasts = beasts, speed = 450 })

		claim(session, 1)
		expect(claim(session, 1)).toEqual(WRONG)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(60)
	end)

	it("pays nothing for one that is not met", function()
		local player, session =
			PenSteps.seeded(h, USER_ID, { beasts = PenSteps.beasts(4, "meadow_common") })

		expect(claim(session, 1)).toEqual({ ok = false, code = "incomplete" })

		expect(h.ctx.Wallet.balanceOf(session)).toBe(0)
		expect(told(player)).toBe(0)
	end)

	it("still pays a goal whose Speed a rebirth took", function()
		local _, session = PenSteps.seeded(h, USER_ID, { speed = 0, rebirths = 1, goalsDone = 3 })

		expect(claim(session, 4)).toEqual({ ok = true, value = GoalsConfig.RewardMin })
	end)
end)

describe("ClaimGoal after a sale", function()
	it(
		"asks again for the beast that was sold before the claim, and pays once it is back",
		function()
			local beasts = PenSteps.beasts(5, "meadow_common")
			local _, session = PenSteps.seeded(h, USER_ID, { beasts = beasts })
			local sale = { index = 1, species = "meadow_common" }
			expect(ServerHarness.act(h, session, "SellBeast", sale).ok).toBe(true)
			expect(claim(session, 1)).toEqual({ ok = false, code = "incomplete" })

			h.ctx.Pen.admit(session, { species = "meadow_common" })
			expect(claim(session, 1)).toEqual({ ok = true, value = 60 })
		end
	)
end)

describe("ClaimGoal after the last goal", function()
	it("refuses, and nobody who did more goals than there are breaks", function()
		local last = #GoalsConfig.List
		local player, session = PenSteps.seeded(h, USER_ID, { rebirths = 5, goalsDone = last })
		expect(claim(session, last)).toEqual(WRONG)
		expect(told(player)).toBe(last)

		local other, ahead = PenSteps.seeded(h, USER_ID + 1, { goalsDone = last + 7 })
		expect(claim(ahead, last)).toEqual(WRONG)
		expect(told(other)).toBe(last + 7)
	end)
end)

describe("The goals between servers", function()
	it("goes on at the same goal, with the coins paid once", function()
		local saved = { beasts = PenSteps.beasts(5, "meadow_common") }
		local player, session = PenSteps.seeded(h, USER_ID, saved)
		claim(session, 1)
		h.players:leave(player)
		local kept = PenSteps.saved(h, USER_ID)
		ServerHarness.destroy(h)
		boot()
		h.store:seed(PenSteps.keyOf(USER_ID), kept)
		local back, again = ServerHarness.enter(h, USER_ID, Vector3.new(0, 3, 0))

		expect(told(back)).toBe(1)
		expect(claim(again, 1)).toEqual(WRONG)
		expect(h.ctx.Wallet.balanceOf(again)).toBe(60)
	end)
end)
