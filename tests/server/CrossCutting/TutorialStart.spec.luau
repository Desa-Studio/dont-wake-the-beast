--!strict
-- Tests for Tutorial, around the steps: when it starts, the protection it asks Trip for and a
-- player whose tutorial fails.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeTrip = require(ReplicatedStorage.Tests.fakes.FakeTrip)
local HarnessModules = require(ReplicatedStorage.Tests.server.HarnessModules)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local USER_ID = 7101

local h: Harness
local trip: FakeTrip.FakeTrip
-- Every StepDone, in order.
local steps: { number }
-- What tells that the last player to enter sees the game, and how many waits for it were stopped.
local seen: () -> ()
local stopped: number

local function listen()
	steps = {}
	h.ctx.Tutorial.StepDone:Connect(function(_session: Session, done: number)
		table.insert(steps, done)
	end)
end

-- Boots every module with a FakeTrip in the place of Trip.
local function bootWithFakeTrip()
	jest.resetModules()
	trip = FakeTrip.new()
	local modules = HarnessModules.withDevTools()
	modules[assert(table.find(modules, "Trip"), "expected Trip")] = trip
	h = ServerHarness.boot({ modules = modules })
	listen()
end

-- Boots every module with players who see the game only when a test calls `seen`.
local function bootWithPresence()
	jest.resetModules()
	stopped = 0
	h = ServerHarness.boot({
		whenConnected = function(_player: Player, fn: () -> ()): () -> ()
			seen = fn
			return function()
				stopped += 1
			end
		end,
	})
	listen()
end

-- Trip says the player of `session` loaded a new beast of `species`. Returns its id.
local function load(session: Session, species: string): string
	local beastId = h.ctx.Beasts.spawn(species, Vector3.new(0, 1, -200))
	trip.setLoad(session, { weight = 1, restless = false })
	trip.BeastLoaded:Fire(session, beastId)
	return beastId
end

-- Trip says the player of `session` delivered `beastId`.
local function deliver(session: Session, beastId: string)
	trip.setLoad(session, nil)
	trip.BeastDelivered:Fire(session, beastId)
end

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The protection of the first beast", function()
	beforeEach(bootWithFakeTrip)

	it("asks Trip to protect the first Common", function()
		local _, session = TutorialSteps.enter(h, USER_ID, 0)
		local first = load(session, Config.FirstSpecies)
		expect(trip.protections).toEqual({ { session = session, on = true } })

		deliver(session, first)
		expect(h.ctx.Tutorial.stepOf(session)).toBe(2)
		load(session, Config.FirstSpecies)
		expect(#trip.protections).toBe(1)
	end)

	it("protects the next Common of a player who lost the first", function()
		local _, session = TutorialSteps.enter(h, USER_ID, 0)
		load(session, Config.FirstSpecies)
		trip.setLoad(session, nil)
		load(session, Config.FirstSpecies)

		expect(#trip.protections).toBe(2)
	end)

	it("protects no other species and no player who finished", function()
		local _, session = TutorialSteps.enter(h, USER_ID, 0)
		load(session, "meadow_epic")
		local _, veteran = TutorialSteps.enter(h, USER_ID + 1, 6)
		load(veteran, Config.FirstSpecies)

		expect(trip.protections).toEqual({})
	end)
end)

describe("The start of the tutorial", function()
	beforeEach(bootWithPresence)

	it("waits until the player sees the game", function()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		TutorialSteps.settle(h)
		expect(steps).toEqual({})
		expect(TutorialSteps.shown(h, player)).toBe("none")

		seen()
		TutorialSteps.settle(h)
		expect(steps).toEqual({ 0 })
		expect(TutorialSteps.shown(h, player)).toBe("1 capture")
	end)

	it("counts the beast loaded before it started", function()
		local _, session = TutorialSteps.enter(h, USER_ID, 0)
		local spot = Vector3.new(0, 3, -200)
		h.ctx.Movement.teleport(session, CFrame.new(spot))
		local beastId = h.ctx.Beasts.spawn(Config.FirstSpecies, spot + Vector3.new(0, 0, 2))
		TutorialSteps.capture(h, session, assert(h.ctx.Beasts.get(beastId)))

		seen()
		expect(steps).toEqual({ 0, 1 })
	end)

	it("never starts for a player who left before", function()
		local player = TutorialSteps.enter(h, USER_ID, 0)
		h.players:leave(player)
		expect(stopped).toBe(1)

		seen()
		TutorialSteps.settle(h)
		expect(steps).toEqual({})
	end)
end)

describe("A tutorial that fails", function()
	beforeEach(bootWithFakeTrip)

	it("does not stop those of the other players", function()
		local _, broken = TutorialSteps.enter(h, USER_ID, 0)
		local player, session = TutorialSteps.enter(h, USER_ID + 1, 0)
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local count = trip.countOf
		-- Reason: `countOf` is read-only for the peers; this test makes it fail for one player.
		local open = trip :: any
		open.countOf = function(asked: Session): number
			if asked == broken then
				error("the load cannot be read")
			end
			return count(asked)
		end
		load(session, Config.FirstSpecies)
		TutorialSteps.settle(h)

		expect(TutorialSteps.shown(h, player)).toBe("2 deliver")
		expect(Log.counter("Tutorial", "tick_failed") > 0).toBe(true)
	end)
end)
