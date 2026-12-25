--!strict
-- Tests for the goals of a first time (spec 010): an Energy Drink, which gives back half of it, and the beast of
-- another player calmed. Each once, and only for who did it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Goals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 7411
-- Long enough for PlayerStateSync to send again to the same player.
local SEND_SECONDS = 0.1
local WRONG = { ok = false, code = "wrong_goal" }
local INCOMPLETE = { ok = false, code = "incomplete" }
local LISTED = #Config.List
-- What a drink costs with no rebirth.
local PRICE = 2000
-- And what the night peddler asks for one then.
local HIS_PRICE = 1000

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function told(player: Player): Goal.Tally
	ServerHarness.step(h, SEND_SECONDS)
	local tally = assert(ServerHarness.lastState(h, player, "goalTally"), "expected the tally")
	-- Reason: Goals publishes a Tally under this key.
	return tally :: any
end

local function claim(session: Session, id: string): Context.ActionResult
	for index, goal in Config.Big do
		if goal.Id == id then
			return ServerHarness.act(h, session, "ClaimGoal", { goal = LISTED + index })
		end
	end
	error(`no goal "{id}"`)
end

local function drink(session: Session)
	expect(ServerHarness.act(h, session, "BuyEnergyDrink", {}).ok).toBe(true)
end

describe("The goal of a first Energy Drink", function()
	it("gives back half of it, once, to who drank", function()
		local player, session = PenSteps.seeded(h, USER_ID, { goalsDone = LISTED, coins = 5000 })
		expect(claim(session, "drink")).toEqual(INCOMPLETE)

		drink(session)
		expect(told(player).big.drankFor2000).toBe(true)
		expect(claim(session, "drink")).toEqual({ ok = true, value = PRICE / 2 })
		expect(h.ctx.Wallet.balanceOf(session)).toBe(5000 - PRICE / 2)

		drink(session)
		expect(claim(session, "drink")).toEqual(WRONG)
	end)

	it("gives back what it cost, not what one costs after a rebirth", function()
		local _, session =
			PenSteps.seeded(h, USER_ID, { goalsDone = LISTED, coins = 1e6, speed = 1e6 })
		drink(session)
		expect(ServerHarness.act(h, session, "Rebirth", {}).ok).toBe(true)
		-- One more at the new price changes nothing.
		h.ctx.Wallet.change(session, 1e6, "goal")
		drink(session)
		expect(claim(session, "drink")).toEqual({ ok = true, value = PRICE / 2 })
	end)
end)

-- Buys from the night peddler, who is there, the Energy Drink he brings, and returns what it took.
local function drinkOfHis(player: Player, session: Session): number
	PeddlerSteps.toHim(h, session)
	local stock = assert(ServerHarness.lastState(h, player, "peddler"), "expected his stock") :: any
	local before = h.ctx.Wallet.balanceOf(session)
	for shelf, offer in stock.offers do
		if offer.goods == "Drink" then
			local args = { visit = stock.visit, shelf = shelf }
			expect(ServerHarness.act(h, session, "BuyFromPeddler", args).ok).toBe(true)
		end
	end
	return before - h.ctx.Wallet.balanceOf(session)
end

describe("The goal of a first Energy Drink and the one of the night peddler", function()
	it("is done with his, and gives back half of what he asked", function()
		local player, session = PenSteps.seeded(h, USER_ID, { goalsDone = LISTED, coins = 5000 })
		PeddlerSteps.open(h, "Drink")

		expect(drinkOfHis(player, session)).toBe(HIS_PRICE)
		expect(claim(session, "drink")).toEqual({ ok = true, value = HIS_PRICE / 2 })

		drink(session)
		expect(claim(session, "drink")).toEqual(WRONG)
	end)

	it(
		"makes nobody any coins, though a rebirth came between his price and the purchase",
		function()
			local player, session =
				PenSteps.seeded(h, USER_ID, { goalsDone = LISTED, coins = 1e6, speed = 1e6 })
			PeddlerSteps.open(h, "Drink")
			expect(ServerHarness.act(h, session, "Rebirth", {}).ok).toBe(true)
			h.ctx.Wallet.change(session, 1e6, "goal")

			expect(drinkOfHis(player, session)).toBe(HIS_PRICE)
			expect(claim(session, "drink")).toEqual({ ok = true, value = HIS_PRICE / 2 })
		end
	)

	it("is not done with anything else of his", function()
		local player, session = PenSteps.seeded(h, USER_ID, { goalsDone = LISTED, coins = 1e6 })
		PeddlerSteps.open(h, "Speed")
		PeddlerSteps.toHim(h, session)
		local stock =
			assert(ServerHarness.lastState(h, player, "peddler"), "expected his stock") :: any
		local args = { visit = stock.visit, shelf = 1 }
		expect(stock.offers[1].goods).toBe("Speed")
		expect(ServerHarness.act(h, session, "BuyFromPeddler", args).ok).toBe(true)

		expect(claim(session, "drink")).toEqual(INCOMPLETE)
	end)
end)

describe("The goal of a first Energy Drink that was bought before", function()
	it("is neither asked of nor paid to who had one before it was theirs", function()
		-- Long over by now.
		local player, session =
			PenSteps.seeded(h, USER_ID, { goalsDone = LISTED, coins = 9000, drinkUntil = 5 })
		expect(told(player).big).toEqual({ drink = true })
		expect(claim(session, "drink")).toEqual(WRONG)
	end)

	it("is skipped too when the drink came just before the end of the list", function()
		local player, session = PenSteps.seeded(h, USER_ID, {
			goalsDone = LISTED - 1,
			coins = 5000,
			biomes = { "Swamp", "Canyon" },
		})
		drink(session)
		expect(told(player).big).toEqual({})
		expect(ServerHarness.act(h, session, "ClaimGoal", { goal = LISTED }).ok).toBe(true)
		expect(told(player).big).toEqual({ drink = true })
	end)

	it("waits for its claim in another server", function()
		local _, session = PenSteps.seeded(h, USER_ID, {
			goalsDone = LISTED,
			drinkUntil = 5,
			goalTally = { big = { drank0 = true }, giant = false, errands = 0, count = 0 },
		})
		expect(claim(session, "drink")).toEqual({ ok = true, value = PRICE / 2 })
	end)
end)

describe("The goal of a first nap in the Dream Bed", function()
	local PEN = PenSteps.beasts(4, "meadow_common")

	local function bed(session: Session, on: boolean)
		local args = { index = 1, species = "meadow_common", on = on }
		expect(ServerHarness.act(h, session, "DreamBed", args).ok).toBe(true)
	end

	it("is done as a beast goes to bed, though it is woken up, and pays once", function()
		local player, session = PenSteps.seeded(h, USER_ID, { goalsDone = 1, beasts = PEN })
		expect(claim(session, "nap")).toEqual(INCOMPLETE)

		bed(session, true)
		expect(told(player).big.tucked).toBe(true)
		bed(session, false)
		expect(claim(session, "nap").ok).toBe(true)
		expect(told(player).big.nap).toBe(true)
		expect(claim(session, "nap")).toEqual(WRONG)
	end)

	it("waits for the first beasts, and forgets no nap from before them", function()
		local _, session = PenSteps.seeded(h, USER_ID, { goalsDone = 0, beasts = PEN })
		bed(session, true)
		expect(claim(session, "nap")).toEqual(WRONG)
		expect(ServerHarness.act(h, session, "ClaimGoal", { goal = 1 }).ok).toBe(true)
		expect(claim(session, "nap").ok).toBe(true)
	end)

	it("is done for who used the bed before there was a goal", function()
		local slept, before = PenSteps.seeded(h, USER_ID, { goalsDone = 5, dreamsDone = 1 })
		expect(told(slept).big.tucked).toBe(true)
		expect(claim(before, "nap").ok).toBe(true)

		local asleep = PenSteps.beasts(1, "meadow_common")
		asleep[1].wakesAt = h.wallNow() + 500
		local sleeping = PenSteps.seeded(h, USER_ID + 1, { goalsDone = 5, beasts = asleep })
		expect(told(sleeping).big.tucked).toBe(true)

		-- The first one ever, which woke up while they were away.
		local over = PenSteps.beasts(1, "meadow_common")
		over[1].wakesAt = h.wallNow() - 60
		local back = PenSteps.seeded(h, USER_ID + 2, { goalsDone = 5, beasts = over })
		expect(told(back).big.tucked).toBe(true)
	end)
end)

describe("The goal of helping a friend", function()
	it("is done by who was paid for it, whenever it was, and pays once", function()
		local player, session = PenSteps.seeded(h, USER_ID, { goalsDone = 3 })
		-- What Trip does when a Calm raises the restless beast of another player.
		expect(h.ctx.Wallet.change(session, 20, "help").ok).toBe(true)
		expect(told(player).big).toEqual({ helped = true })
		expect(claim(session, "help")).toEqual(WRONG)

		local profile = assert(session.profile, "expected a profile")
		profile.goalsDone = LISTED
		expect(claim(session, "help")).toEqual({ ok = true, value = Config.RewardMin })
		expect(claim(session, "help")).toEqual(WRONG)
	end)

	it("is not done with any other coins", function()
		local _, session = PenSteps.seeded(h, USER_ID, { goalsDone = LISTED })
		expect(h.ctx.Wallet.change(session, 20, "close").ok).toBe(true)
		expect(claim(session, "help")).toEqual(INCOMPLETE)
	end)
end)
