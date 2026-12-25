--!strict
-- Tests for the goals past the list (spec 009): the beasts an errand counts, the coins of each one, once,
-- and what is kept between servers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Goals)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CollectionSteps = require(ReplicatedStorage.Tests.server.Services.CollectionSteps)
local GiantSteps = require(ReplicatedStorage.Tests.server.Services.Giant.GiantSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 7311
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
local WRONG = { ok = false, code = "wrong_goal" }
local PAID = { ok = true, value = Config.RewardMin }
local INCOMPLETE = { ok = false, code = "incomplete" }
local LISTED, BIG = #Config.List, #Config.Big

local h: ServerHarness.Harness

local function boot()
	jest.resetModules()
	h = ServerHarness.boot()
end

beforeEach(boot)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function told(player: Player): Goal.Tally
	ServerHarness.step(h, SEND_SECONDS)
	local tally = assert(ServerHarness.lastState(h, player, "goalTally"), "expected the tally")
	-- Reason: Goals publishes a Tally under this key.
	return tally :: any
end

local function claim(session: Session, goal: number): Context.ActionResult
	return ServerHarness.act(h, session, "ClaimGoal", { goal = goal })
end

local function bigNumber(id: string): number
	for index, goal in Config.Big do
		if goal.Id == id then
			return LISTED + index
		end
	end
	error(`no goal "{id}"`)
end

-- The number of the errand `turn` of the round.
local function errand(turn: number): number
	return LISTED + BIG + turn
end

local function tally(fields: { [string]: unknown }): { [string]: unknown }
	local made: { [string]: unknown } = { big = {}, giant = false, errands = 0, count = 0 }
	for field, value in fields do
		made[field] = value
	end
	return made
end

describe("An errand", function()
	it("counts the beasts that come home from the goal of Canyon on", function()
		local player, session = PenSteps.seeded(h, USER_ID, { goalsDone = Config.ErrandsFrom })
		CollectionSteps.deliver(h, session, "meadow_common")
		expect(told(player).count).toBe(1)

		local early, before =
			PenSteps.seeded(h, USER_ID + 1, { goalsDone = Config.ErrandsFrom - 1 })
		CollectionSteps.deliver(h, before, "meadow_common")
		expect(told(early).count).toBe(0)
	end)

	it("counts only what it asks for, and no more than it asks", function()
		local player, session = PenSteps.seeded(h, USER_ID, {
			goalsDone = Config.ErrandsFrom,
			goalTally = tally({ errands = 2, count = 2 }),
		})
		CollectionSteps.deliver(h, session, "meadow_common")
		expect(told(player).count).toBe(2)
		CollectionSteps.deliver(h, session, "meadow_rare")
		expect(told(player).count).toBe(3)
		CollectionSteps.deliver(h, session, "meadow_rare")
		expect(told(player).count).toBe(3)
	end)

	it("pays once and gives way to the next one, which starts at none", function()
		local player, session = PenSteps.seeded(h, USER_ID, {
			goalsDone = Config.ErrandsFrom,
			beasts = PenSteps.beasts(4, "meadow_epic"),
			goalTally = tally({ count = 5 }),
		})
		local rate = h.ctx.Pen.rateOf(session)

		local pays = math.max(math.floor(rate * Config.ErrandSeconds), Config.RewardMin)
		expect(claim(session, errand(1))).toEqual({ ok = true, value = pays })
		expect(claim(session, errand(1))).toEqual(WRONG)
		expect(claim(session, errand(2))).toEqual(INCOMPLETE)

		expect(h.ctx.Wallet.balanceOf(session)).toBe(pays)
		expect({ told(player).errands, told(player).count }).toEqual({ 1, 0 })
	end)
end)

-- A player whose errand in course is the one after `errands` of them, with `fields` in their profile.
local function with(errands: number, fields: { [string]: unknown }?): (Player, Session)
	local saved: { [string]: unknown } =
		{ goalsDone = Config.ErrandsFrom, goalTally = tally({ errands = errands }) }
	for field, value in fields or {} do
		saved[field] = value
	end
	return PenSteps.seeded(h, USER_ID, saved)
end

describe("An errand that is no fetch", function()
	it("counts the seconds on the treadmill, and none off it", function()
		local player, session = with(1)
		ServerHarness.run(h, 5)
		expect(told(player).count).toBe(0)

		jest.spyOn(h.ctx.Treadmill, "isTraining").mockReturnValue(true)
		ServerHarness.run(h, 10)
		local count = told(player).count
		expect({ count, count >= 8 and count <= 11 }).toEqual({ count, true })
		ServerHarness.run(h, 60)
		expect(told(player).count).toBe(60)
		expect(claim(session, errand(2)).ok).toBe(true)
	end)

	it("counts a visit by passing near the giant, and not from the plot", function()
		local player, session = with(3)
		ServerHarness.run(h, 3)
		expect(told(player).count).toBe(0)

		GiantSteps.put(h, session, GiantSteps.light("Bull", 1))
		ServerHarness.run(h, 3)
		expect(told(player).count).toBe(1)
	end)
end)

describe("The errand of an upgrade", function()
	it("counts an upgrade that is bought", function()
		local player, session = with(5, { coins = 1000 })
		expect(ServerHarness.act(h, session, "BuyUpgrade", { name = "Feeder" }).ok).toBe(true)
		expect(told(player).count).toBe(1)
	end)

	it("passes by the upgrade when the player comes with nothing to buy it with", function()
		local player = with(5)
		expect(told(player).errands).toBe(6)
	end)

	it("passes by the upgrade when its turn comes and the coins do not reach", function()
		local player, session = with(4, { goalTally = tally({ errands = 4, count = 3 }) })
		expect(claim(session, errand(5)).ok).toBe(true)
		expect(told(player).errands).toBe(6)
	end)
end)

describe("A visit and a rebirth", function()
	it("gives way to another errand when the giant is too far for the new Speed", function()
		local all = { "Swamp", "Canyon", "Frost", "Volcano" }
		-- Easily enough Speed for the Salamander.
		local player, session = with(19, { biomes = all, speed = 1e6, coins = 1e6 })
		expect(told(player).errands).toBe(19)

		expect(ServerHarness.act(h, session, "Rebirth", {}).ok).toBe(true)

		expect(told(player).errands).toBe(20)
	end)
end)

describe("An errand saved with another list", function()
	it("is one that exists, whatever the number", function()
		for index, errands in { 4, 9, 1003 } do
			local player, session = PenSteps.seeded(h, USER_ID + index, {
				goalsDone = LISTED,
				coins = 1000,
				goalTally = tally({ errands = errands, count = 2 }),
			})
			expect(told(player).errands).toBe(errands)
			local turn = errands % #Config.Errands + 1
			expect(claim(session, errand(turn))).never.toEqual(WRONG)
		end
	end)
end)

describe("A big goal", function()
	it("pays once what the player has, in any order", function()
		local player, session = PenSteps.seeded(h, USER_ID, {
			goalsDone = LISTED,
			rebirths = 4,
			collection = { frost_legendary = { Normal = true } },
		})

		expect(claim(session, bigNumber("rebirth4"))).toEqual(PAID)
		expect(claim(session, bigNumber("legendary"))).toEqual(PAID)
		expect(claim(session, bigNumber("legendary"))).toEqual(WRONG)
		expect(claim(session, bigNumber("rebirth5"))).toEqual(INCOMPLETE)

		expect(told(player).big).toEqual({ rebirth4 = true, legendary = true })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(2 * Config.RewardMin)
	end)

	it("waits for the end of the list", function()
		local _, session = PenSteps.seeded(h, USER_ID, { goalsDone = LISTED - 1, rebirths = 4 })
		expect(claim(session, bigNumber("rebirth4"))).toEqual(WRONG)
	end)

	it("of the giant is done by who helped to calm one, long after it slept again", function()
		local player, session = PenSteps.seeded(h, USER_ID, {})
		GiantSteps.wake(h, "Bull")
		GiantSteps.help(h, session, "Bull", 1)
		ServerHarness.run(h, GiantRules.goalFor(1) + 1)

		expect(told(player).giant).toBe(true)
		h.players:leave(player)
		-- Reason: saved data is plain tables.
		local kept: any = PenSteps.saved(h, USER_ID)
		expect(kept.goalTally.giant).toBe(true)
	end)
end)

describe("The goals past the list between servers", function()
	it("go on where they were", function()
		local player, session = PenSteps.seeded(h, USER_ID, {
			goalsDone = LISTED,
			goalTally = tally({ big = { rebirth3 = true }, errands = 10, count = 1 }),
		})
		CollectionSteps.deliver(h, session, "meadow_rare")
		h.players:leave(player)
		local kept = PenSteps.saved(h, USER_ID)
		ServerHarness.destroy(h)
		boot()
		h.store:seed(PenSteps.keyOf(USER_ID), kept)
		local back = ServerHarness.enter(h, USER_ID, Vector3.new(0, 3, 0))

		expect(told(back)).toEqual(tally({ big = { rebirth3 = true }, errands = 10, count = 2 }))
	end)
end)
