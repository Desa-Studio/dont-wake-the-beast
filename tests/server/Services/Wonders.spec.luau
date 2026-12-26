--!strict
-- Tests for Wonders: every client knows which rare beasts sleep and where, wherever they are; and a
-- star falls on a beast, which changes in front of everybody (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local WondersConfig = require(ReplicatedStorage.Shared.Config.Wonders)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Wonder = require(ReplicatedStorage.Shared.Types.Wonder)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER, OTHER, LATE = 8000000001, 8000000002, 8000000003
local SPAWN = Vector3.new(0, 3, 0)
local PLACE = Vector3.new(20, 1, -200)
local SEND_SECONDS = 0.2
local STAR = WondersConfig.Star

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	-- Of the beasts the server starts with, none has a mutation.
	local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
	jest.spyOn(SpawnRules, "rollMutation").mockReturnValue(nil)
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- What the client of `player` knows of `key` once everything was sent.
local function toldTo(player: Player, key: string): any
	ServerHarness.step(h, SEND_SECONDS)
	return ServerHarness.lastState(h, player, key)
end

local function wondersOf(player: Player): { Wonder.WonderView }
	return toldTo(player, "wonders") or {}
end

local function beast(id: string): Beast.Record
	return assert(h.ctx.Beasts.get(id), `expected the beast {id}`)
end

-- The player of `session` holds next to `id`, without finishing.
local function hold(session: Context.Session, id: string)
	h.ctx.Movement.teleport(session, CFrame.new(beast(id).position + Vector3.new(0, 2, 2)))
	local started = ServerHarness.act(h, session, "CaptureStart", { beastId = id })
	assert(started.ok, "expected the capture to start")
end

local function capture(session: Context.Session, id: string)
	hold(session, id)
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	assert(
		ServerHarness.act(h, session, "CaptureFinish", { beastId = id }).ok,
		"expected the beast"
	)
end

-- Lets the time pass until `before` seconds before the next star lands. The clock of the players is
-- that of the server here.
local function untilFall(before: number)
	ServerHarness.step(h, StarRules.nextFall(h.clock:now()) - h.clock:now() - before)
end

describe("Wonders", function()
	it(
		"tells every session of a Crystal or a Shadow, with where it sleeps and since when",
		function()
			local first = ServerHarness.enter(h, USER, SPAWN)
			local second = ServerHarness.enter(h, OTHER, SPAWN)
			local at = h.clock:now()
			local id = h.ctx.Beasts.spawn("swamp_common", PLACE, "Crystal")

			local view = {
				id = id,
				species = "swamp_common",
				kind = "Crystal",
				biome = "Swamp",
				x = PLACE.X,
				z = PLACE.Z,
				at = at,
				fell = false,
			}
			expect(wondersOf(first)).toEqual({ view })
			expect(wondersOf(second)).toEqual({ view })
		end
	)

	it("tells nobody of a Golden nor of a normal one", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		h.ctx.Beasts.spawn("swamp_common", PLACE, "Golden")
		h.ctx.Beasts.spawn("swamp_common", PLACE)

		expect(wondersOf(player)).toEqual({})
	end)

	it("tells of a Legendary as one, whatever its mutation", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		h.ctx.Beasts.spawn("swamp_legendary", PLACE, "Shadow")

		expect(wondersOf(player)[1].kind).toBe("Legendary")
	end)
end)

describe("Wonders that end", function()
	it("forgets it once somebody captures it", function()
		local _, session = ServerHarness.enter(h, USER, SPAWN)
		local other = ServerHarness.enter(h, OTHER, SPAWN)
		local id = h.ctx.Beasts.spawn("meadow_common", Vector3.new(20, 1, -100), "Shadow")
		expect(#wondersOf(other)).toBe(1)

		capture(session, id)

		expect(wondersOf(other)).toEqual({})
	end)

	it("forgets one that vanishes", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		local id = h.ctx.Beasts.spawn("swamp_legendary", PLACE)
		expect(#wondersOf(player)).toBe(1)

		h.ctx.Beasts.apply(id, "Vanished")

		expect(wondersOf(player)).toEqual({})
	end)

	it("tells who joins late, with the time it had come at", function()
		local at = h.clock:now()
		h.ctx.Beasts.spawn("swamp_common", PLACE, "Shadow")
		ServerHarness.step(h, 60)

		local late = ServerHarness.enter(h, LATE, SPAWN)

		expect(wondersOf(late)[1].at).toBe(at)
	end)
end)

describe("Wonders star", function()
	it("is told WarnSeconds before it falls, in a biome somebody has open", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		untilFall(STAR.WarnSeconds + 1)
		expect(toldTo(player, "star")).toBeNil()

		untilFall(STAR.WarnSeconds - 0.5)
		local star = toldTo(player, "star") :: Wonder.StarView

		expect(star.biome).toBe("Meadow")
		expect(star.at).toBeCloseTo(StarRules.nextFall(h.clock:now()), 3)
		-- What it will turn the beast into, nobody knows yet.
		expect(star.kind).toBeNil()
	end)

	it("changes the beast it falls on, says into what and is gone", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		untilFall(5)
		local star = toldTo(player, "star") :: Wonder.StarView

		ServerHarness.step(h, 5)

		local record = beast(star.id)
		expect(record.mutation).toBeDefined()
		expect(record.state).toBe("Sleeping")
		local beasts = assert(h.root:FindFirstChild("Beasts"), "expected the models")
		local model = assert(beasts:FindFirstChild(star.id), "expected its model")
		expect(model:GetAttribute("Mutation")).toBe(record.mutation)
		expect(toldTo(player, "star").kind).toBe(record.mutation)
		ServerHarness.step(h, STAR.TellSeconds)
		expect(toldTo(player, "star")).toBeNil()
	end)
end)

describe("Wonders star and its beast", function()
	it("turns to another beast when somebody starts to capture its own", function()
		local player, session = ServerHarness.enter(h, USER, SPAWN)
		untilFall(8)
		local before = toldTo(player, "star") :: Wonder.StarView
		hold(session, before.id)

		local after = toldTo(player, "star") :: Wonder.StarView

		expect(after.id).never.toBe(before.id)
		expect(after.biome).toBe(before.biome)
		expect(after.at).toBe(before.at)
		ServerHarness.step(h, 8)
		expect(beast(before.id).mutation).toBeNil()
		expect(beast(after.id).mutation).toBeDefined()
	end)
end)

describe("Wonders star without a beast", function()
	it("does not fall in a server without players", function()
		untilFall(-1)
		for _, record in h.ctx.Beasts.all() do
			expect(record.mutation).toBeNil()
		end
	end)

	it("does not fall for who is still in the tutorial", function()
		local player, session = ServerHarness.enter(h, USER, SPAWN)
		assert(session.profile, "expected a profile").tutorialStep = 0
		-- Nor does a Golden Moon turn any (GoldenMoonTurns.spec).
		local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
		jest.spyOn(NightRules, "moonOf").mockReturnValue(nil)
		untilFall(STAR.WarnSeconds - 0.5)
		expect(toldTo(player, "star")).toBeNil()
		untilFall(-1)
		for _, record in h.ctx.Beasts.all() do
			expect(record.mutation).toBeNil()
		end
	end)

	it("never falls on a Legendary nor on a beast with a mutation", function()
		ServerHarness.enter(h, USER, SPAWN)
		for _, record in h.ctx.Beasts.all() do
			if BeastRegistry.get(record.species).biome == "Meadow" then
				h.ctx.Beasts.mutate(record.id, "Golden")
			end
		end
		h.ctx.Beasts.spawn("meadow_legendary", Vector3.new(0, 1, -300))
		untilFall(-1)

		for _, record in h.ctx.Beasts.all() do
			-- The one that a goal lays for the player came after, and no star falls on it.
			local isMeadow = BeastRegistry.get(record.species).biome == "Meadow"
				and record.laidFor == nil
			local isLegendary = BeastRegistry.get(record.species).rarity == "Legendary"
			expect(record.mutation).toBe(if isMeadow and not isLegendary then "Golden" else nil)
		end
	end)
end)

describe("Wonders star of a tester", function()
	it("comes with the nights of a tester who moves the clock", function()
		local player = ServerHarness.enter(h, USER, SPAWN)
		h.ctx.Night.jump("Golden")
		-- The dawn of this night or of the next one.
		local seen: Wonder.StarView? = nil
		for _ = 1, 2 * Night.EverySeconds do
			ServerHarness.step(h, 1)
			seen = seen or ServerHarness.lastState(h, player, "star") :: any
		end
		local star = assert(seen, "expected a star")
		local shift = h.ctx.Night.now() - h.clock:now()
		local fall = star.at + shift
		expect(math.abs(StarRules.nextFall(fall - 1) - fall) < 1.5).toBe(true)
	end)

	it("falls when a tester asks for one, whoever is there", function()
		local player, session = ServerHarness.enter(h, USER, SPAWN)
		assert(session.profile, "expected a profile").tutorialStep = 0
		expect(h.ctx.Wonders.callStar()).toBe(true)

		local star = toldTo(player, "star") :: Wonder.StarView
		expect(star.at).toBeCloseTo(h.clock:now() - SEND_SECONDS + STAR.WarnSeconds, 3)
	end)
end)
