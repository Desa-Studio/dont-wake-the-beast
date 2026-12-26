--!strict
-- Tests for Goals, the trips between the goals of the list (spec 013): the beast that is laid near for each, what
-- counts for it, and what is paid by itself because the player had it when its turn came.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GoalsConfig = require(ReplicatedStorage.Shared.Config.Goals)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local TutorialConfig = require(ReplicatedStorage.Shared.Config.Tutorial)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7801
-- Long enough for a look of Goals, once a second, and its message.
local LOOK_SECONDS = 1.4

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The number of the goal `id` for ClaimGoal.
local function numberOf(id: string): number
	for index, goal in GoalsConfig.List do
		if goal.Id == id then
			return index
		end
	end
	for index, goal in GoalsConfig.Big do
		if goal.Id == id then
			return #GoalsConfig.List + index
		end
	end
	error(`no goal "{id}"`)
end

local function claim(session: Context.Session, id: string): Context.ActionResult
	return ServerHarness.act(h, session, "ClaimGoal", { goal = numberOf(id) })
end

-- A player with `done` goals of the list and the marks `big`, and `more` saved.
local function enter(
	done: number,
	big: { string },
	more: PenSteps.Saved?
): (Player, Context.Session)
	local marks = {}
	for _, id in big do
		marks[id] = true
	end
	local saved: PenSteps.Saved = {
		goalsDone = done,
		goalTally = { big = marks, giant = false, errands = 0, count = 0 },
		beasts = PenSteps.beasts(5, "meadow_common"),
	}
	for field, value in more or {} do
		saved[field] = value
	end
	local player, session = PenSteps.seeded(h, USER_ID, saved)
	ServerHarness.run(h, LOOK_SECONDS)
	return player, session
end

-- The beasts laid for the player that sleep.
local function laid(): { Beast.Record }
	local found = {}
	for _, beast in h.ctx.Beasts.all() do
		if beast.state == "Sleeping" and beast.laidFor == USER_ID then
			table.insert(found, beast)
		end
	end
	return found
end

local function told(player: Player): unknown
	return ServerHarness.lastState(h, player, "goalBeast")
end

local function bring(session: Context.Session, beast: Beast.Record)
	h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(2, 2, 0)))
	TutorialSteps.capture(h, session, beast)
	TutorialSteps.deliver(h, session)
	ServerHarness.run(h, LOOK_SECONDS)
end

local function countOf(session: Context.Session): number
	return assert(session.profile, "expected a profile").goalTally.count
end

describe("The beast of a trip", function()
	it("sleeps near, for that player alone, and the client is told where", function()
		local player = enter(1, {})
		expect(#laid()).toBe(1)
		local beast = laid()[1]
		expect({ beast.species, beast.mutation }).toEqual({ "meadow_rare" })
		expect(told(player)).toEqual({ x = beast.position.X, z = beast.position.Z })
	end)

	it("ends its goal once it is home, which pays and lays none for the treadmill", function()
		local player, session = enter(1, {})
		bring(session, laid()[1])
		expect(countOf(session)).toBe(1)
		expect(claim(session, "rare1").ok).toBe(true)
		ServerHarness.run(h, LOOK_SECONDS)

		expect(countOf(session)).toBe(0)
		expect(#laid()).toBe(0)
		expect(told(player)).toBeNil()
		expect(claim(session, "rare1").ok).toBe(false)
	end)

	it("comes again for who lost it, one at a time", function()
		local player, session = enter(2, {})
		local first = laid()[1]
		h.ctx.Movement.teleport(session, CFrame.new(first.position + Vector3.new(2, 2, 0)))
		TutorialSteps.capture(h, session, first)
		ServerHarness.run(h, LOOK_SECONDS)
		expect(#laid()).toBe(0)
		expect(told(player)).toBeNil()

		ServerHarness.die(h, player)
		h.players:spawn(player)
		ServerHarness.run(h, LOOK_SECONDS)
		expect(#laid()).toBe(1)
		expect(laid()[1].id).never.toBe(first.id)
	end)

	it("is not there for who was reborn", function()
		enter(1, {}, { rebirths = 1 })
		expect(#laid()).toBe(0)
	end)

	it("goes away with its player", function()
		local player = enter(1, {})
		h.players:leave(player)
		expect(#laid()).toBe(0)
	end)
end)

describe("The golden beast of a trip", function()
	it(
		"is the golden Epic for the goal that asks for it: another Epic does not count nor take it",
		function()
			local _, session = enter(3, { "epic2", "stretch400", "epic3", "stretch500" })
			local golden = laid()[1]
			expect({ golden.species, golden.mutation }).toEqual({ "meadow_epic", "Golden" })
			local id = h.ctx.Beasts.spawn("meadow_epic", golden.position + Vector3.new(0, 0, 30))
			bring(session, assert(h.ctx.Beasts.get(id), "expected a wild one"))
			expect(countOf(session)).toBe(0)
			expect(claim(session, "epic4").ok).toBe(false)
			expect(laid()[1].mutation).toBe("Golden")

			bring(session, laid()[1])
			expect(countOf(session)).toBe(1)
			expect(claim(session, "epic4").ok).toBe(true)
		end
	)
end)

describe("The beast of the first goal", function()
	it("does not come for ever to who sells what they bring", function()
		local _, session = enter(0, {}, { beasts = PenSteps.beasts(4, "meadow_common") })
		local brought = 0
		while #laid() > 0 and brought < 10 do
			brought += 1
			bring(session, laid()[1])
			local sale = { index = 1, species = h.ctx.Pen.entriesOf(session)[1].species }
			expect(ServerHarness.act(h, session, "SellBeast", sale).ok).toBe(true)
			ServerHarness.run(h, LOOK_SECONDS)
		end
		expect(brought).toBe(GoalsConfig.NearMost)
		expect(countOf(session)).toBe(GoalsConfig.NearMost)
	end)

	it("comes to who has three at home until they have five, and leaves nothing counted", function()
		local _, session = enter(0, {}, { beasts = PenSteps.beasts(3, "meadow_common") })
		bring(session, laid()[1])
		expect(#laid()).toBe(1)
		bring(session, laid()[1])
		expect(claim(session, "beasts5").ok).toBe(true)
		expect(countOf(session)).toBe(0)
	end)
end)

describe("A trip that a rebirth took", function()
	it("leaves nothing counted for the errands", function()
		local _, session = enter(2, {}, {
			goalTally = { big = {}, giant = false, errands = 0, count = 1 },
			rebirths = 1,
		})
		expect(claim(session, "upgrades3").ok).toBe(true)
		expect(countOf(session)).toBe(0)
	end)
end)

describe("What counts for a trip", function()
	it("is any beast as good as the one it asks for, and no lesser one", function()
		local _, session = enter(1, {})
		h.ctx.Trip.BeastDelivered:Fire(session, h.ctx.Beasts.spawn("meadow_common", Vector3.zero))
		expect(countOf(session)).toBe(0)
		h.ctx.Trip.BeastDelivered:Fire(session, h.ctx.Beasts.spawn("meadow_epic", Vector3.zero))
		expect(countOf(session)).toBe(1)
		-- No more than it needs.
		h.ctx.Trip.BeastDelivered:Fire(session, h.ctx.Beasts.spawn("meadow_epic", Vector3.zero))
		expect(countOf(session)).toBe(1)
	end)

	it("lays nothing while the golden beast of the tutorial waits", function()
		local player, session = TutorialSteps.enter(h, USER_ID, TutorialRules.STEPS - 1, {
			beasts = PenSteps.beasts(3, TutorialConfig.RareSpecies),
			collection = { [TutorialConfig.RareSpecies] = { Normal = true } },
			coins = 100,
			speed = 150,
		})
		TutorialSteps.upgrade(h, session)
		ServerHarness.run(h, LOOK_SECONDS)
		expect(#laid()).toBe(1)
		expect(told(player)).toBeNil()

		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)
		ServerHarness.run(h, LOOK_SECONDS)
		-- Four at home: the fifth sleeps near.
		expect(h.ctx.Pen.countOf(session)).toBe(4)
		expect(#laid()).toBe(1)
		expect(laid()[1].mutation).toBeNil()
	end)
end)

describe("What the player had when its turn came", function()
	it("is paid with the trip before it, and nobody is asked for it", function()
		local _, session = enter(1, {}, { speed = 450 })
		bring(session, laid()[1])
		local before = h.ctx.Wallet.balanceOf(session)
		local paid = claim(session, "rare1")

		local profile = assert(session.profile, "expected a profile")
		expect(profile.goalsDone).toBe(2)
		local value = (paid :: any).value
		expect(h.ctx.Wallet.balanceOf(session) - before).toBe(2 * value)
		expect(claim(session, "speed300").ok).toBe(false)
	end)

	it("still waits to be claimed by who comes back with it", function()
		local _, session = enter(4, {}, { collection = { meadow_epic = { Normal = true } } })
		expect(assert(session.profile, "expected a profile").goalsDone).toBe(4)
		expect(claim(session, "epic").ok).toBe(true)
	end)
end)
