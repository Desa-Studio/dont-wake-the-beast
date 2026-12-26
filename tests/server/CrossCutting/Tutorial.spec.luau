--!strict
-- Tests for Tutorial: the seven steps of a new player, done with the actions of the game, in order,
-- out of order, and across deaths, exits and rebirths (E01, decision D90).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PersistenceConfig = require(ReplicatedStorage.Shared.Config.Persistence)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local USER_ID = 7001
-- The first delivery a new player has to make within (E01).
local E01_SECONDS = 120
-- How close a player who walks gets to a beast to capture it.
local BESIDE = 4

local h: Harness
-- Every StepDone, in order.
local steps: { number }

-- Boots with `options` and listens to the steps.
local function boot(options: ServerHarness.Options?)
	jest.resetModules()
	h = ServerHarness.boot(options)
	steps = {}
	h.ctx.Tutorial.StepDone:Connect(function(_session: Session, done: number)
		table.insert(steps, done)
	end)
end

beforeEach(function()
	boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("The seven steps", function()
	it("walks a new player through the seven steps", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		expect(steps).toEqual({ 0 })
		expect(TutorialSteps.shown(h, player)).toBe("1 capture")

		TutorialSteps.capturePointed(h, player, session)
		expect(TutorialSteps.shown(h, player)).toBe("2 deliver")
		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.shown(h, player)).toBe("3 collect")
		TutorialSteps.collect(h, player, session, 1)
		expect(TutorialSteps.shown(h, player)).toBe("4 uncommon")
		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.shown(h, player)).toBe("5 train")
		TutorialSteps.train(h, session, Config.TrainSeconds + 1)
		expect(TutorialSteps.shown(h, player)).toBe("6 rare")
		TutorialSteps.capturePointed(h, player, session)
		expect(TutorialSteps.shown(h, player)).toBe("6 bring")
		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.shown(h, player)).toBe("7 collect")
		TutorialSteps.collect(h, player, session, 12)
		expect(TutorialSteps.shown(h, player)).toBe("7 upgrade")
		TutorialSteps.upgrade(h, session)
		-- The golden beast that waits after the last step is of TutorialGolden.spec.
		expect(TutorialSteps.shown(h, player)).toBe("7 golden")
		expect(steps).toEqual({ 0, 1, 2, 3, 4, 5, 6, 7 })
		expect(h.ctx.Tutorial.stepOf(session)).toBe(7)
	end)
end)

describe("The first beast", function()
	it("brings the first beast home in under two minutes", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		local start = h.clock:now()
		local beast = TutorialSteps.target(h, player)

		local position = beast.position
		TutorialSteps.walk(h, session, { x = position.X, z = position.Z }, BESIDE)
		TutorialSteps.capture(h, session, beast)
		TutorialSteps.walk(h, session, CartSteps.plotOf(h, session).delivery.center, 0)
		ServerHarness.run(h, 0.2)

		expect(h.ctx.Tutorial.stepOf(session)).toBe(2)
		expect(h.clock:now() - start < E01_SECONDS).toBe(true)
	end)

	it("saves each step", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		TutorialSteps.capturePointed(h, player, session)
		-- With the player still in: the save that leaving always makes would hide a missing one.
		ServerHarness.run(h, PersistenceConfig.SaveGapSeconds + 1)

		expect(PenSteps.saved(h, USER_ID).tutorialStep).toBe(1)
	end)
end)

describe("Steps out of order", function()
	it("fires each skipped step in order", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 4, {
			beasts = PenSteps.beasts(1, "meadow_rare"),
			speed = 149,
			upgrades = { Pen = 0, Feeder = 1, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		})
		TutorialSteps.settle(h)
		expect(steps).toEqual({})

		h.ctx.Treadmill.addSpeed(session, 1)
		TutorialSteps.settle(h)
		expect(steps).toEqual({ 5, 6, 7 })
		expect(TutorialSteps.shown(h, player)).toBe("7 golden")
	end)

	it("waits on its step while the player does something else", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0, { coins = 100 })
		TutorialSteps.train(h, session, Config.TrainSeconds + 1)
		TutorialSteps.upgrade(h, session)
		expect(TutorialSteps.shown(h, player)).toBe("1 capture")
		expect(steps).toEqual({ 0 })

		CartSteps.capture(h, session, "meadow_rare")
		TutorialSteps.deliver(h, session)
		TutorialSteps.collect(h, player, session, 1)
		expect(steps).toEqual({ 0, 1, 2, 3, 4, 5, 6, 7 })
	end)
end)

describe("A beast lost on the way", function()
	it("does not get stuck on an Epic captured first", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		CartSteps.capture(h, session, "meadow_epic")
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe("2 deliver")

		CartSteps.untilAwake(h, session, 1)
		TutorialSteps.settle(h)
		expect(h.ctx.Trip.countOf(session)).toBe(0)
		expect(TutorialSteps.shown(h, player)).toBe("2 capture")
		expect(TutorialSteps.target(h, player).species).toBe(Config.FirstSpecies)
	end)

	it("sends a player who dies with the beast to another one", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		local lost = TutorialSteps.capturePointed(h, player, session)
		ServerHarness.die(h, player)
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe("2 capture")
		expect(TutorialSteps.target(h, player).id).never.toBe(lost.id)

		h.players:spawn(player)
		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)
		expect(steps).toEqual({ 0, 1, 2 })
	end)
end)

describe("A player who comes back", function()
	it("does not show it to a player who finished", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 7)
		PenSteps.carryHome(h, player, session)
		TutorialSteps.settle(h)

		expect(steps).toEqual({})
		expect(ServerHarness.stateCount(h, player, "tutorial")).toBe(0)
	end)

	it("goes on where the player left it", function()
		local goals = { "capture", "capture", "collect", "uncommon", "train", "rare", "collect" }
		for done, goal in goals do
			local userId = USER_ID + done
			local first = TutorialSteps.enter(h, userId, done - 1)
			h.players:leave(first)
			local player, session = ServerHarness.enter(h, userId, CartSteps.MEADOW)
			TutorialSteps.settle(h)

			expect(TutorialSteps.shown(h, player)).toBe(`{done} {goal}`)
			expect(h.ctx.Tutorial.stepOf(session)).toBe(done - 1)
			h.players:leave(player)
		end
	end)

	it("captures again after leaving with the beast in the arms", function()
		local first, firstSession = TutorialSteps.enter(h, USER_ID, 0)
		TutorialSteps.capturePointed(h, first, firstSession)
		h.players:leave(first)

		local player, session = ServerHarness.enter(h, USER_ID, CartSteps.MEADOW)
		TutorialSteps.settle(h)
		expect(TutorialSteps.shown(h, player)).toBe("2 capture")
		TutorialSteps.capturePointed(h, player, session)
		TutorialSteps.deliver(h, session)
		expect(h.ctx.Tutorial.stepOf(session)).toBe(2)
	end)
end)

describe("A rebirth in the tutorial", function()
	it("keeps the step through a rebirth", function()
		local player, session =
			RebirthSteps.enter(h, USER_ID, RebirthSteps.e14(h, { tutorialStep = 2 }))
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")
		TutorialSteps.settle(h)

		expect(h.ctx.Tutorial.stepOf(session)).toBe(2)
		expect(TutorialSteps.shown(h, player)).toBe("3 collect")
	end)

	it("keeps the last step through a rebirth, which takes the coins", function()
		local player, session = RebirthSteps.enter(
			h,
			USER_ID,
			RebirthSteps.e14(h, {
				tutorialStep = 6,
				upgrades = {
					Pen = 0,
					Feeder = 0,
					CalmKit = 0,
					SoftGrip = 0,
					Cage = 0,
					Suspension = 0,
				},
			})
		)
		expect(TutorialSteps.shown(h, player)).toBe("7 upgrade")
		assert(RebirthSteps.act(h, session, "Rebirth").ok, "expected a rebirth")
		TutorialSteps.settle(h)

		expect(h.ctx.Tutorial.stepOf(session)).toBe(6)
		expect(TutorialSteps.shown(h, player)).toBe("7 collect")
	end)
end)
