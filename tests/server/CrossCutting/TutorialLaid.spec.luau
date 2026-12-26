--!strict
-- Tests for Tutorial, the beasts it lays for one player: near, their own, and nobody else's (spec 013).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local TutorialRules = require(ReplicatedStorage.Shared.Rules.TutorialRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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

type Session = Context.Session

local USER_ID = 7401
local PLOTS = 8
-- The steps done of who is asked for a Snorehorn, and of who finished.
local ASKS_FOR_RARE = 5
local DONE = TutorialRules.STEPS

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The sleeping beasts laid for `userId`.
local function laidFor(userId: number): { Beast.Record }
	local found = {}
	for _, beast in h.ctx.Beasts.all() do
		if beast.state == "Sleeping" and beast.laidFor == userId then
			table.insert(found, beast)
		end
	end
	return found
end

-- Puts the player of `session` beside `beast`.
local function goTo(session: Session, beast: Beast.Record)
	h.ctx.Movement.teleport(session, CFrame.new(beast.position + Vector3.new(2, 2, 0)))
end

describe("The Snorehorn of the tutorial", function()
	it("sleeps nearer than any other, normal, and the arrow leads to it", function()
		local player = TutorialSteps.enter(h, USER_ID, ASKS_FOR_RARE)

		local target = TutorialSteps.target(h, player)
		expect({ target.species, target.laidFor }).toEqual({ Config.RareSpecies, USER_ID })
		expect({ target.mutation, target.size }).toEqual({})
		for _, spawn in SpawnRules.points(SpawnRules.seedOf(h.ctx.deps), "Meadow") do
			if spawn.species == Config.RareSpecies then
				expect(target.position.Z > spawn.point.z + 60).toBe(true)
			end
		end
	end)

	it("is laid again for who lost it, and goes once one is home", function()
		local player, session = TutorialSteps.enter(h, USER_ID, ASKS_FOR_RARE)
		local first = TutorialSteps.capturePointed(h, player, session)
		ServerHarness.die(h, player)
		TutorialSteps.settle(h)
		local second = TutorialSteps.target(h, player)
		expect(second.id).never.toBe(first.id)
		expect(second.laidFor).toBe(USER_ID)

		h.players:spawn(player)
		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)
		expect(h.ctx.Tutorial.stepOf(session)).toBe(6)
		expect(#laidFor(USER_ID)).toBe(0)
	end)
end)

describe("The Dandy Dozer of the tutorial", function()
	it("sleeps near and for its player, and never wakes up on its way home", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 3)
		expect(TutorialSteps.shown(h, player)).toBe("4 uncommon")
		local target = TutorialSteps.target(h, player)
		expect({ target.species, target.laidFor }).toEqual({ Config.SecondSpecies, USER_ID })
		local strip = WorldLayout.biome("Meadow")
		expect(-target.position.Z - strip.start < 0.25 * strip.length).toBe(true)

		TutorialSteps.capturePointed(h, player, session)
		expect(TutorialSteps.shown(h, player)).toBe("4 deliver")
		ServerHarness.run(h, 100)
		expect(h.ctx.Trip.countOf(session)).toBe(1)
		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.shown(h, player)).toBe("5 train")
	end)

	it("does not go away in front of who takes a wild one first", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 3)
		local target = TutorialSteps.target(h, player)
		PenSteps.carry(h, player, session)
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe("4 deliver")
		expect(#laidFor(USER_ID)).toBe(1)
		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.target(h, player).id).toBe(target.id)
	end)

	it("is not asked of who has an Uncommon or better", function()
		for index, species in { "meadow_uncommon", "meadow_epic" } do
			local player = TutorialSteps.enter(h, USER_ID + index, 3, {
				beasts = PenSteps.beasts(1, species),
			})
			TutorialSteps.settle(h)
			expect(TutorialSteps.shown(h, player)).toBe("5 train")
		end
	end)
end)

describe("The Snorehorn of the tutorial and the others who play", function()
	it("goes with the player", function()
		local player = TutorialSteps.enter(h, USER_ID, ASKS_FOR_RARE)
		expect(#laidFor(USER_ID)).toBe(1)
		h.players:leave(player)
		expect(#laidFor(USER_ID)).toBe(0)
	end)

	it("is one for each of eight who come at once, apart from every other beast", function()
		for index = 1, PLOTS do
			TutorialSteps.enter(h, USER_ID + index, ASKS_FOR_RARE)
		end
		for index = 1, PLOTS do
			local mine = laidFor(USER_ID + index)
			expect({ index, #mine }).toEqual({ index, 1 })
			for _, other in h.ctx.Beasts.all() do
				local gap = (other.position - mine[1].position).Magnitude
				expect({ other.id, other.id == mine[1].id or gap >= 11.5 }).toEqual({
					other.id,
					true,
				})
			end
		end
	end)
end)

describe("The Snorehorn of the tutorial without room for it", function()
	-- A row of Commons at `z`, with no room for another beast.
	local function fill(z: number)
		local half = WorldLayout.biome("Meadow").width / 2
		for x = -half, half, 10 do
			h.ctx.Beasts.spawn("meadow_common", Vector3.new(x, 1, z))
		end
	end

	it("is laid a row behind when its own is full", function()
		local strip = WorldLayout.biome("Meadow")
		local z = -(strip.start + Config.RareAlong * strip.length)
		fill(z)
		local player = TutorialSteps.enter(h, USER_ID, ASKS_FOR_RARE)
		local target = TutorialSteps.target(h, player)
		expect(target.laidFor).toBe(USER_ID)
		expect(target.position.Z).toBeCloseTo(z - 12, 3)
	end)

	it("is the nearest one that sleeps, and no large one while there is another", function()
		local strip = WorldLayout.biome("Meadow")
		local z = -(strip.start + Config.RareAlong * strip.length)
		fill(z)
		fill(z - 12)
		fill(z + 12)
		h.ctx.Beasts.spawn(Config.RareSpecies, Vector3.new(-90, 1, z - 26), nil, "Large")
		local normal = h.ctx.Beasts.spawn(Config.RareSpecies, Vector3.new(-90, 1, z - 34))

		local player = TutorialSteps.enter(h, USER_ID, ASKS_FOR_RARE)
		expect(TutorialSteps.target(h, player).id).toBe(normal)
	end)
end)

describe("A beast laid for somebody else", function()
	it("cannot be captured, nor hears who runs by", function()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		local _, thief = TutorialSteps.enter(h, USER_ID + 1, DONE)
		local beast = TutorialSteps.target(h, player)
		goTo(thief, beast)

		local answer = ServerHarness.act(h, thief, "CaptureStart", { beastId = beast.id })
		expect(answer).toEqual({ ok = false, code = "not_available" })
		expect(h.ctx.Trip.bringHome(thief, beast.id)).toBe(false)

		h.ctx.Movement.setSprint(thief, true)
		ServerHarness.run(h, 1)
		expect(h.ctx.Beasts.noticedUntil(beast.id, USER_ID + 1)).toBeNil()
		expect(TutorialSteps.target(h, player).id).toBe(beast.id)
	end)

	-- Two accounts would make as many golden ones as they like otherwise.
	it("is nobody's once its player lost it on the way", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		local _, other = TutorialSteps.enter(h, USER_ID + 1, DONE)
		local beast = TutorialSteps.capturePointed(h, player, session)
		ServerHarness.die(h, player)
		ServerHarness.run(h, 0.5)
		local lost = assert(h.ctx.Beasts.get(beast.id), "expected the beast")
		expect(lost.state).toBe("Loose")
		goTo(other, lost)

		local answer = ServerHarness.act(h, other, "CaptureStart", { beastId = beast.id })
		expect(answer).toEqual({ ok = false, code = "not_available" })
	end)
end)

describe("TutorialRules.laidPoint", function()
	it("is as deep as it is asked, whatever the plot", function()
		local strip = WorldLayout.biome("Meadow")
		for index = 1, PLOTS do
			local point =
				assert(TutorialRules.laidPoint(1, index, Config.RareAlong, {}), "expected room")
			expect(point.z).toBeCloseTo(-(strip.start + Config.RareAlong * strip.length), 3)
		end
	end)
end)
