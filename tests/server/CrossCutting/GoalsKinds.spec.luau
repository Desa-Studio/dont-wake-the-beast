--!strict
-- Tests for Goals, the last trips before the first rebirth (spec 015): each goes for a beast of its own, only one like
-- it counts, nobody else is told of it, and one of Swamp that came home before Swamp opened leaves its goal to do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GoalsConfig = require(ReplicatedStorage.Shared.Config.Goals)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local GuardSteps = require(ReplicatedStorage.Tests.server.Services.GuardSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session
type Kind = { id: string, species: string, mutation: string?, size: string?, stray: string? }

local USER_ID, OTHER = 7901, 7902
local LOOK_SECONDS = 1.4
-- How many goals of the list are done for who has the one of Swamp next.
local BEFORE_SWAMP_BEAST = 0
for index, goal in GoalsConfig.List do
	if goal.Id == "swampBeast" then
		BEFORE_SWAMP_BEAST = index - 1
	end
end

local KINDS: { Kind } = {
	{ id = "epic5", species = "meadow_epic", size = "Large" },
	{ id = "epic6", species = "swamp_common", stray = "Meadow" },
	{ id = "epic7", species = "meadow_rare", mutation = "Crystal" },
	{ id = "epic9", species = "meadow_epic", size = "Small" },
	{ id = "epic10", species = "swamp_uncommon", stray = "Meadow" },
	{ id = "epic11", species = "meadow_rare", mutation = "Golden", size = "Large" },
}

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- A player with `done` goals of the list, `big` marked, and `more` saved.
local function enter(
	done: number,
	big: { [string]: boolean },
	more: PenSteps.Saved?
): (Player, Session)
	local saved: PenSteps.Saved = {
		goalsDone = done,
		goalTally = { big = big, giant = false, errands = 0, count = 0 },
		beasts = PenSteps.beasts(5, "meadow_common"),
		speed = 1800,
	}
	for field, value in more or {} do
		saved[field] = value
	end
	local player, session = PenSteps.seeded(h, USER_ID, saved)
	ServerHarness.run(h, LOOK_SECONDS)
	return player, session
end

-- A player who has the goal of Big `id` next.
local function enterAt(id: string): (Player, Session)
	local big, after = {}, 0
	for _, goal in GoalsConfig.Big do
		if goal.Id == id then
			after = goal.After or 0
			break
		elseif goal.After then
			big[goal.Id] = true
		end
	end
	return enter(after, big)
end

local function laid(): Beast.Record?
	for _, beast in h.ctx.Beasts.all() do
		if beast.state == "Sleeping" and beast.laidFor == USER_ID then
			return beast
		end
	end
	return nil
end

local function bring(session: Session, beast: Beast.Record)
	h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(2, 2, 0)))
	TutorialSteps.capture(h, session, beast)
	TutorialSteps.deliver(h, session)
	ServerHarness.run(h, LOOK_SECONDS)
end

-- A beast that anybody may take, `species` at `z`.
local function wild(species: string, z: number): Beast.Record
	return assert(
		h.ctx.Beasts.get(h.ctx.Beasts.spawn(species, Vector3.new(0, 1, z))),
		"expected it"
	)
end

local function countOf(session: Session): number
	return assert(session.profile, "expected a profile").goalTally.count
end

describe("The beasts of the last trips", function()
	for _, kind in KINDS do
		it(`are each one of its own: {kind.id}`, function()
			local _, session = enterAt(kind.id)
			local beast = assert(laid(), "expected one laid")
			expect({
				id = kind.id,
				species = beast.species,
				mutation = beast.mutation,
				size = beast.size,
				stray = beast.stray,
			}).toEqual(kind)
			-- What came home instead is a beast more, and theirs still sleeps.
			bring(session, wild("meadow_uncommon", -200))
			expect(countOf(session)).toBe(0)
			bring(session, assert(laid(), "expected it still there"))
			expect(countOf(session)).toBe(1)
		end)
	end

	it("are news for nobody else, nor on the board of the server", function()
		local other = ServerHarness.enter(h, OTHER, Vector3.new(0, 3, 0))
		local player = enterAt("epic7")
		expect(assert(laid(), "expected one laid").mutation).toBe("Crystal")
		for _, one in { other, player } do
			for _, wonder in ServerHarness.lastState(h, one, "wonders") or {} :: any do
				expect(wonder.species).never.toBe("meadow_rare")
			end
		end
	end)
end)

describe("A beast of Swamp that is laid in Meadow", function()
	it("says so to the client from the start, whose button would show a padlock", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot({ world = true })
		enterAt("epic6")
		local id = assert(laid(), "expected one laid").id
		local stray: unknown = nil
		for _, item in h.root:GetDescendants() do
			if item:GetAttribute("BeastId") == id then
				stray = item:GetAttribute("Stray")
			end
		end
		expect(stray).toBe("Meadow")
	end)
end)

describe("What an older game saved of these goals", function()
	it("is not paid again: the last stretch of the treadmill keeps its mark", function()
		local big =
			{ stretch1200 = true, stretch1400 = true, stretch1600 = true, stretch1800 = true }
		for _, goal in GoalsConfig.Big do
			if goal.After and string.sub(goal.Id, 1, 4) == "epic" and goal.Id ~= "epic12" then
				big[goal.Id] = true
			end
		end
		local _, session = enter(6, big)
		local coins = h.ctx.Wallet.balanceOf(session)
		bring(session, assert(laid(), "expected the last one"))
		expect(countOf(session)).toBe(1)
		expect(h.ctx.Wallet.balanceOf(session) - coins).toBe(0)
	end)
end)

describe("The trip with a mother", function()
	it("is, for the last one, only for hers", function()
		local _, session = enterAt("epic12")
		bring(session, wild("meadow_epic", -200))
		expect(countOf(session)).toBe(0)
		bring(session, assert(laid(), "expected it still there"))
		expect(countOf(session)).toBe(1)
	end)

	it("gives the beast back, mother and all, to who lost it on the way", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		h = ServerHarness.boot({ world = true, guards = 0.001 })
		local player, session = enterAt("epic8")
		local first = assert(laid(), "expected one laid")
		h.ctx.Movement.teleport(session, CFrame.new(first.position + Vector3.new(2, 2, 0)))
		TutorialSteps.capture(h, session, first)
		expect(GuardSteps.told(h, player)).toEqual({ "first" })

		h.ctx.Trip.cancel(session)
		ServerHarness.run(h, 15)
		local again = assert(laid(), "expected another one")
		expect(again.id).never.toBe(first.id)
		expect(again.mother).toBe("Kind")
		bring(session, again)
		expect(countOf(session)).toBe(1)
	end)
end)

describe("The goal of a beast of Swamp", function()
	-- Whether the goal in course of the player of `session` is that one and is met.
	local function isMet(session: Session): boolean
		local number = BEFORE_SWAMP_BEAST + 1
		return ServerHarness.act(h, session, "ClaimGoal", { goal = number }).ok
	end

	local function openSwamp(session: Session)
		local profile = assert(session.profile, "expected a profile")
		profile.goalsDone, profile.rebirths = BEFORE_SWAMP_BEAST, 1
		profile.speed = 5000
		table.insert(profile.biomes, "Swamp")
	end

	it("is still to do for who brought one before Swamp opened", function()
		local _, session = enterAt("epic6")
		bring(session, assert(laid(), "expected one laid"))
		openSwamp(session)
		expect(isMet(session)).toBe(false)

		bring(session, wild("swamp_common", -560))
		expect(isMet(session)).toBe(true)
	end)

	it("is done for who had one of there with what an older game saved", function()
		local _, session = enter(BEFORE_SWAMP_BEAST, {}, {
			rebirths = 1,
			biomes = { "Swamp" },
			collection = { swamp_common = { Normal = true } },
		})
		expect(isMet(session)).toBe(true)
	end)
end)

describe("GoalRules.earlyOf", function()
	it("names a biome until one is hauled from there", function()
		local early = GoalRules.earlyOf({
			big = { [GoalRules.earlyMark("Swamp")] = true },
			giant = false,
			errands = 0,
			count = 0,
		})
		expect(early).toEqual({ Swamp = true })
		early = GoalRules.earlyOf({
			big = {
				[GoalRules.earlyMark("Swamp")] = true,
				[GoalRules.hauledMark("Swamp")] = true,
			},
			giant = false,
			errands = 0,
			count = 0,
		})
		expect(early).toEqual({})
	end)
end)
