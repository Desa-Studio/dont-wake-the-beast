--!strict
-- Tests for Tutorial, the first beast of a new player (N-D02 of spec 009): one of their own sleeps near the
-- entrance of Meadow, so that the first trip is short, and nobody else's trip changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Point = WorldLayout.Point

local USER_ID = 7301
-- What the first trip saves each way, in studs: 3 s at the pace of a new player, and in all 5 at most.
local LEAST_SAVED = 48
local MOST_SAVED = 80
local PLOTS = 8

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Each sleeping beast of the world, in the order they were made.
local function sleeping(): { Beast.Record }
	local found = {}
	for _, beast in h.ctx.Beasts.all() do
		if beast.state == "Sleeping" then
			table.insert(found, beast)
		end
	end
	return found
end

describe("The first beast of a new player", function()
	it("sleeps near the entrance of Meadow, and the arrow leads to it", function()
		local before = #sleeping()

		local player = TutorialSteps.enter(h, USER_ID, 0)

		expect(#sleeping()).toBe(before + 1)
		local target = TutorialSteps.target(h, player)
		expect(target.id).toBe(sleeping()[before + 1].id)
		expect(target.species).toBe(Config.FirstSpecies)
		expect({ target.mutation, target.size }).toEqual({})
	end)

	it("is one for each, and moves none of the others", function()
		local before = sleeping()
		local targets: { [string]: true } = {}
		for index = 1, PLOTS do
			local player = TutorialSteps.enter(h, USER_ID + index, 0)
			targets[TutorialSteps.target(h, player).id] = true
		end

		local count = 0
		for _ in targets do
			count += 1
		end
		expect(count).toBe(PLOTS)
		local after = sleeping()
		expect(#after).toBe(#before + PLOTS)
		for index, beast in before do
			expect(after[index]).toEqual(beast)
		end
	end)
end)

describe("The first beast of a new player, afterwards", function()
	it("is not there for who took a beast already", function()
		local before = #sleeping()

		TutorialSteps.enter(h, USER_ID, 1)
		TutorialSteps.enter(h, USER_ID + 1, 6)

		expect(#sleeping()).toBe(before)
	end)

	it("goes when the player leaves or takes another one", function()
		local before = #sleeping()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		h.players:leave(player)
		expect(#sleeping()).toBe(before)

		local _, session = TutorialSteps.enter(h, USER_ID + 1, 0)
		local other = sleeping()[1]
		h.ctx.Movement.teleport(session, CFrame.new(other.position + Vector3.new(2, 2, 0)))
		TutorialSteps.capture(h, session, other)

		expect(#sleeping()).toBe(before - 1)
	end)
end)

describe("The first beast that somebody else takes", function()
	it("is not put back when somebody else takes it", function()
		local before = #sleeping()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		local _, thief = TutorialSteps.enter(h, USER_ID + 1, 6)
		TutorialSteps.capturePointed(h, player, thief)

		expect(#sleeping()).toBe(before)
		expect(TutorialSteps.shown(h, player)).toBe("1 capture")
		h.players:leave(player)
		TutorialSteps.enter(h, USER_ID, 0)
		expect(#sleeping()).toBe(before)
	end)

	it("comes back with a player who left without it", function()
		local before = #sleeping()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		h.players:leave(player)

		TutorialSteps.enter(h, USER_ID, 0)

		expect(#sleeping()).toBe(before + 1)
	end)

	it("is no place for a star", function()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		local target = TutorialSteps.target(h, player)

		local function isHeld(): boolean
			return false
		end
		expect(StarRules.canFall(target, isHeld)).toBe(false)
		expect(StarRules.canFall(sleeping()[1], isHeld)).toBe(true)
	end)
end)

describe("Where the first beast sleeps", function()
	it("is clear, apart from the others, and saves some four seconds each way", function()
		local blocks = PathRules.blocks(PathRules.fixed(), Config.WayRoom)
		local function studs(from: Point, to: Point): number
			return PathRules.lengthOf(PathRules.around(from, to, blocks))
		end
		local saved, trips = 0, 0
		for seed = 1, 6 do
			local solid = SpawnRules.blocked(seed, "Meadow")
			local potholes = ZoneRules.grown(SpawnRules.potholes(seed, "Meadow"), 2)
			local taken: { Point } = {}
			for index = 1, PLOTS do
				local point = assert(TutorialRules.firstPoint(seed, index, taken), "expected room")
				expect(ZoneRules.isClear(point, solid)).toBe(true)
				expect(ZoneRules.isClear(point, potholes)).toBe(true)
				for _, other in taken do
					expect(math.abs(other.x - point.x) >= 12).toBe(true)
				end
				table.insert(taken, point)
				local plot = WorldLayout.plot(index)
				local nearest: Point?, least = nil, math.huge
				for _, spawn in SpawnRules.points(seed, "Meadow") do
					local home = plot.delivery.center
					local far = (spawn.point.x - home.x) ^ 2 + (spawn.point.z - home.z) ^ 2
					if spawn.species == Config.FirstSpecies and far < least then
						nearest, least = spawn.point, far
					end
				end
				local old = assert(nearest, "expected a Common")
				saved += studs(plot.spawn, old) - studs(plot.spawn, point)
				saved += studs(old, plot.delivery.center) - studs(point, plot.delivery.center)
				trips += 2
			end
		end
		expect(saved / trips > LEAST_SAVED and saved / trips < MOST_SAVED).toBe(true)
	end, 60000)
end)
