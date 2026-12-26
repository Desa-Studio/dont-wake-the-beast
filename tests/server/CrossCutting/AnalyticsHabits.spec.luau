--!strict
-- Tests for what Analytics tells of the new things of the game (spec 011, AD): the mother, the Dream Bed, Sam, the
-- goals and the bubbles; and that nobody can flood it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local GuardSteps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)
local PeddlerSteps = require(ReplicatedStorage.Tests.server.Services.PeddlerSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8123456789
local COMMON, RARE = "meadow_common", "meadow_rare"
local ON_TREADMILL = Vector3.new(-161, 3, 12)

local h: ServerHarness.Harness

-- The fields of each custom event `name` the sink was sent, in order.
local function fieldsOf(name: string): { { string } }
	local found = {}
	for _, entry in h.analytics.sent do
		if entry.event.kind == "custom" and entry.event.name == name then
			table.insert(found, entry.event.fields)
		end
	end
	return found
end

local function eventsOf(kind: string): { Analytics.Event }
	local found = {}
	for _, entry in h.analytics.sent do
		if entry.event.kind == kind then
			table.insert(found, entry.event)
		end
	end
	return found
end

local function bed(session: Session, on: boolean)
	local entry = h.ctx.Pen.entriesOf(session)[1]
	local answer = ServerHarness.act(h, session, "DreamBed", {
		index = 1,
		species = entry.species,
		mutation = entry.mutation,
		size = entry.size,
		on = on,
	})
	expect(answer.ok).toBe(true)
end

beforeEach(function()
	jest.resetModules()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Analytics of the mother", function()
	it("tells who got away, where and whether she was their first", function()
		h = GuardSteps.boot()
		local _, session = GuardSteps.take(h, A, RARE)
		GuardSteps.getAway(h, session)
		expect(fieldsOf("Mother")).toEqual({ { "Outran", "Meadow", "Later" } })
	end)

	it("tells who was caught, once however many bites", function()
		h = GuardSteps.boot()
		local _, session = ServerHarness.enter(h, A, GuardSteps.MEADOW)
		h.ctx.Treadmill.addSpeed(session, GuardSteps.TRAINED)
		GuardSteps.capture(h, session, RARE)
		ServerHarness.run(h, 30)
		expect(fieldsOf("Mother")).toEqual({ { "Caught", "Meadow", "First" } })
	end)

	it("tells of one that left for another reason", function()
		h = GuardSteps.boot()
		local _, session = GuardSteps.take(h, A, RARE)
		GuardSteps.runUntil(h, "Run", 5)
		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, 1)
		expect(fieldsOf("Mother")).toEqual({ { "Gone", "Meadow", "Later" } })
	end)
end)

describe("Analytics of the Dream Bed", function()
	it("tells each dream that begins, ends or is cut short, and which one it is", function()
		h = ServerHarness.boot()
		local fields = { beasts = PenSteps.beasts(1, COMMON), dreamsDone = 4 }
		local _, session = PenSteps.seeded(h, A, fields)
		bed(session, true)
		bed(session, false)
		bed(session, true)
		ServerHarness.step(h, 28801)
		expect(fieldsOf("Bed")).toEqual({
			{ "Tucked", "Dream3+" },
			{ "Roused", "Dream3+" },
			{ "Tucked", "Dream3+" },
			{ "Woke", "Dream3+" },
		})
	end)

	it("tells who comes back to a beast that woke up, and who comes back before", function()
		h = ServerHarness.boot()
		local now = h.wallNow()
		local function sleeper(wakesAt: number): { PenSteps.Saved }
			return { { species = COMMON, wakesAt = wakesAt } }
		end
		PenSteps.seeded(h, A, { beasts = sleeper(now - 60), dreamsDone = 1 })
		PenSteps.seeded(h, A + 1, { beasts = sleeper(now + 60) })
		expect(fieldsOf("Bed")).toEqual({ { "Returned", "Dream2" }, { "Early", "Dream1" } })
	end)
end)

describe("Analytics of Sam", function()
	it("tells once per visit who goes up to him, and what they buy", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { coins = 1e9 })
		local other = PenSteps.seeded(h, A + 1, {})
		PeddlerSteps.open(h, "Speed")
		ServerHarness.run(h, 3)
		expect(fieldsOf("Sam")).toEqual({})

		PeddlerSteps.toHim(h, session)
		ServerHarness.run(h, 5)
		expect(fieldsOf("Sam")).toEqual({ { "Near" } })
		local stock: any =
			ServerHarness.lastState(h, assert(session.player, "expected a player"), "peddler")
		for shelf, offer in stock.offers do
			if offer.goods == "Speed" then
				local visit = PeddlerRules.at(h.ctx.Night.now()).visit
				ServerHarness.act(h, session, "BuyFromPeddler", { visit = visit, shelf = shelf })
			end
		end
		expect(fieldsOf("Sam")).toEqual({ { "Near" }, { "Bought", "Speed" } })
		expect(other.UserId).never.toBe(h.analytics.sent[#h.analytics.sent].userId)
	end)

	it("does not count who still learns the game: he sells them nothing", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { tutorialStep = 2 })
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)
		ServerHarness.run(h, 3)
		expect(fieldsOf("Sam")).toEqual({})
	end)

	it("counts nobody beside his place while he is switched off", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { coins = 1e9 })
		h.switches:publish({ sam_enabled = false })
		PeddlerSteps.open(h)
		PeddlerSteps.toHim(h, session)
		ServerHarness.run(h, 3)
		expect(fieldsOf("Sam")).toEqual({})
	end)
end)

describe("Analytics of the goals", function()
	it("has a funnel of the ones in order, and tells each of the others", function()
		h = ServerHarness.boot()
		local _, session =
			PenSteps.seeded(h, A, { speed = 5000, goalsDone = 1, goalTally = tripsDone() })
		expect(ServerHarness.act(h, session, "ClaimGoal", { goal = 2 }).ok).toBe(true)
		expect(eventsOf("funnel")).toEqual({
			{ kind = "funnel", funnel = "Goals", step = 2, name = Goals.List[2].Id },
		})

		local _, ahead = PenSteps.seeded(h, A + 1, {
			rebirths = 5,
			goalsDone = #Goals.List,
			goalTally = { big = {}, giant = false, errands = 0, count = Goals.Errands[1].Need },
		})
		local errand = #Goals.List + #Goals.Big + 1
		expect(ServerHarness.act(h, ahead, "ClaimGoal", { goal = errand }).ok).toBe(true)
		-- The third rebirth, which five are past.
		local big = #Goals.List
		for index, goal in Goals.Big do
			big += if goal.Id == "rebirth3" then index else 0
		end
		expect(ServerHarness.act(h, ahead, "ClaimGoal", { goal = big }).ok).toBe(true)
		expect(fieldsOf("Goal")).toEqual({
			{ "Errand", Goals.Errands[1].Id },
			{ "Big", "rebirth3" },
		})
	end)
end)

describe("Analytics of the training", function()
	local EVERY = Treadmill.Bubbles.Every

	-- Trains `bubbles` bubbles long and pops the first `popped`.
	local function train(session: Session, bubbles: number, popped: number)
		h.ctx.Movement.teleport(session, CFrame.new(ON_TREADMILL))
		expect(ServerHarness.act(h, session, "TreadmillMount", {}).ok).toBe(true)
		ServerHarness.step(h, 0.5)
		for bubble = 1, bubbles do
			ServerHarness.step(h, EVERY)
			if bubble <= popped then
				local answer = ServerHarness.act(h, session, "PopBubble", { bubble = bubble })
				expect(answer.ok).toBe(true)
			end
		end
		ServerHarness.act(h, session, "TreadmillDismount", {})
	end

	it("tells how long it was and how many of its bubbles they popped", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, {})
		train(session, 4, 0)
		train(session, 4, 1)
		train(session, 4, 2)
		expect(fieldsOf("Training")).toEqual({ { "None" }, { "Some" }, { "Most" } })
		local first = eventsOf("custom")[1]
		expect(first.kind == "custom" and first.value).toBe(math.round(4 * EVERY + 0.5))
	end)

	it("says nothing of one that ended before its first bubble", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, {})
		train(session, 0, 0)
		expect(fieldsOf("Training")).toEqual({})
	end)
end)

describe("Analytics and its limit", function()
	local SHARES = Config.MostPerMinute

	-- The player of `session` is paid a coin `times` times, one event each.
	local function pay(session: Session, times: number)
		for _ = 1, times do
			h.ctx.Wallet.change(session, 1, "goal")
		end
	end

	it("sends no more than the share of one player, and goes on with the others", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, {})
		local _, other = PenSteps.seeded(h, A + 1, {})
		pay(session, SHARES.Usual + 20)
		expect(#h.analytics.sent).toBe(SHARES.Usual)
		pay(other, 1)
		expect(#h.analytics.sent).toBe(SHARES.Usual + 1)
	end)

	it("counts any minute, and not one after the other", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, {})
		pay(session, 1)
		ServerHarness.step(h, 50)
		pay(session, SHARES.Usual)
		ServerHarness.step(h, 15)
		-- Only the first one is a minute old.
		pay(session, SHARES.Usual)
		expect(#h.analytics.sent).toBe(SHARES.Usual + 1)
		ServerHarness.step(h, 46)
		pay(session, SHARES.Usual)
		expect(#h.analytics.sent).toBe(2 * SHARES.Usual)
	end)

	it("loses first what costs nothing to repeat, and last how they left", function()
		h = ServerHarness.boot()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, COMMON) })
		for _ = 1, SHARES.Spare do
			h.ctx.Pen.BedUsed:Fire(session, "Tucked", 1)
			h.ctx.Pen.BedUsed:Fire(session, "Roused", 1)
		end
		expect(#fieldsOf("Bed")).toBe(SHARES.Spare)
		pay(session, SHARES.Usual)
		expect(#eventsOf("economy")).toBe(SHARES.Usual - SHARES.Spare)
		h.players:leave(session.player)
		expect(#fieldsOf("Left")).toBe(1)
	end)
end)
