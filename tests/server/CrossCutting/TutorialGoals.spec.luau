--!strict
-- Tests for Tutorial: where it points a player to in each step.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Tutorial)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Tutorial = require(ReplicatedStorage.Shared.Types.Tutorial)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local TutorialSteps = require(ReplicatedStorage.Tests.server.CrossCutting.TutorialSteps)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local USER_ID = 7201

local h: ServerHarness.Harness

-- How far `position` is, on the ground, from the delivery zone of `player`.
local function studsHome(player: Player, position: Vector3): number
	local session = assert(h.ctx.PlayerSession.get(player), "expected a session")
	local home = CartSteps.plotOf(h, session).delivery.center
	return Vector2.new(position.X - home.x, position.Z - home.z).Magnitude
end

-- How far from home the sleeping beast of `species` nearest to it is, among those that are not
-- Large: the tutorial skips those while there are others.
local function nearestStuds(player: Player, species: string): number
	local nearest = math.huge
	for _, beast in h.ctx.Beasts.all() do
		if beast.species == species and beast.state == "Sleeping" and beast.size ~= "Large" then
			nearest = math.min(nearest, studsHome(player, beast.position))
		end
	end
	return nearest
end

-- What the client of `session` is told while it can pay an upgrade: the circle of its own plot.
local function buyingView(session: Context.Session): Tutorial.TutorialView
	local plot = assert(h.ctx.World.plotOf(session), "expected a plot")
	local stand = assert(StandRules.spot(plot, "Upgrades"), "expected a stand")
	return { step = 7, goal = "upgrade", at = stand.center }
end

-- How far from home the beast the tutorial points `player` at is.
local function pointedStuds(player: Player): number
	return studsHome(player, TutorialSteps.target(h, player).position)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Where the tutorial points", function()
	it("points to the nearest sleeping Common", function()
		local player = TutorialSteps.enter(h, USER_ID, 0)

		expect(TutorialSteps.target(h, player).species).toBe(Config.FirstSpecies)
		expect(pointedStuds(player)).toBeCloseTo(nearestStuds(player, Config.FirstSpecies), 3)
	end)
end)

describe("The beast the tutorial points at", function()
	it("keeps pointing to the same beast when a nearer one falls asleep", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		local target = TutorialSteps.target(h, player)
		local home = CartSteps.plotOf(h, session).delivery.center
		h.ctx.Beasts.spawn(Config.FirstSpecies, Vector3.new(home.x, 1, home.z - 60))
		TutorialSteps.settle(h)

		expect(TutorialSteps.target(h, player).id).toBe(target.id)
	end)
end)

describe("Where the tutorial points at home", function()
	it("points home while carrying", function()
		for index, done in { 0, 3, 5 } do
			local player, session = TutorialSteps.enter(h, USER_ID + index, done)
			TutorialSteps.capturePointed(h, player, session)

			local view = assert(TutorialSteps.view(h, player), "expected a tutorial")
			expect(view.at).toEqual(CartSteps.plotOf(h, session).delivery.center)
		end
	end)

	it("takes a beast home before training and then points to the treadmill again", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 4)
		PenSteps.carry(h, player, session)
		TutorialSteps.settle(h)
		local plot = CartSteps.plotOf(h, session)
		expect(TutorialSteps.view(h, player)).toEqual({
			step = 5,
			goal = "deliver",
			at = plot.delivery.center,
		})

		TutorialSteps.deliver(h, session)
		expect(TutorialSteps.view(h, player)).toEqual({
			step = 5,
			goal = "train",
			at = plot.treadmill,
		})
	end)
end)

describe("Where each step at home is", function()
	it("points to the own plate, the own treadmill and the own circle of the upgrades", function()
		local collecting, first = TutorialSteps.enter(h, USER_ID, 2)
		local training, second = TutorialSteps.enter(h, USER_ID + 1, 4)
		local buying, third = TutorialSteps.enter(h, USER_ID + 2, 6, { coins = 100 })

		expect(TutorialSteps.view(h, collecting)).toEqual({
			step = 3,
			goal = "collect",
			at = CartSteps.plotOf(h, first).plate.center,
		})
		expect(TutorialSteps.view(h, training)).toEqual({
			step = 5,
			goal = "train",
			at = CartSteps.plotOf(h, second).treadmill,
		})
		expect(TutorialSteps.view(h, buying)).toEqual(buyingView(third))
	end)

	it("points to the plate in the last step until the player can pay an upgrade", function()
		-- The cheapest one, the first level of the Feeder, costs 100.
		local player, session = TutorialSteps.enter(h, USER_ID, 6, { coins = 99 })
		expect(TutorialSteps.view(h, player)).toEqual({
			step = 7,
			goal = "collect",
			at = CartSteps.plotOf(h, session).plate.center,
		})

		h.ctx.Wallet.change(session, 1, "dev")
		TutorialSteps.settle(h)
		expect(TutorialSteps.view(h, player)).toEqual(buyingView(session))
	end)

	it("sends the goal only when it changes", function()
		local player, session = TutorialSteps.enter(h, USER_ID, 0)
		ServerHarness.run(h, 5)
		expect(ServerHarness.stateCount(h, player, "tutorial")).toBe(1)

		TutorialSteps.capturePointed(h, player, session)
		ServerHarness.run(h, 1)
		expect(ServerHarness.stateCount(h, player, "tutorial")).toBe(2)
	end)
end)
