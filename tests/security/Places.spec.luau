--!strict
-- Tests for what the server decides from where it has each player, with no action to refuse (E09): a
-- delivery and the coins of a pen need the player there, on their own plot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Scene = Scene.Scene

local h: ServerHarness.Harness

-- The attacker, with `saved`, and their neighbour, past the grace of their first characters.
local function enter(saved: { [string]: any }?): Scene
	local scene = Scene.enter(h, { saved = saved, arrange = Scene.none })
	ServerHarness.run(h, Movement.RespawnGraceSeconds)
	return scene
end

-- The attacker's character shows up at `point` without having walked there.
local function appearAt(scene: Scene, point: WorldLayout.Point)
	ServerHarness.moveTo(h, scene.player, Vector3.new(point.x, 3, point.z))
end

-- The balance of both players and the coins on their pens, as a function of time that only a collect,
-- a sale or a delivery writes again.
local function coins(scene: Scene): { unknown }
	local all: { unknown } = {}
	for _, session in { scene.session, scene.neighbour } do
		table.insert(all, h.ctx.Wallet.balanceOf(session))
		table.insert(all, table.clone(h.ctx.Pen.uncollectedOf(session)))
	end
	return all
end

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A beast carried by a player who jumps across the map", function()
	it("stays in the arms: a position no walk explains delivers nothing", function()
		local scene = enter()
		local beastId = CartSteps.capture(h, scene.session)
		ServerHarness.run(h, 0.4)

		appearAt(scene, Scene.ownPlot(scene).delivery.center)
		ServerHarness.run(h, 0.4)

		expect(h.ctx.Trip.cargoOf(scene.session)).toEqual({ beastId })
		expect(h.ctx.Pen.countOf(scene.session)).toBe(0)
	end)

	it("does not mend the cage of the cart on the way", function()
		local scene = enter({ rebirths = 2 })
		CartSteps.capture(h, scene.session)
		CartSteps.untilAwake(h, scene.session, 1)
		ServerHarness.run(h, 1)
		local cage = CartSteps.cage(h, scene.session)
		assert(cage < CartSteps.view(h, scene.session).cageMax, "expected a cage that lost life")

		appearAt(scene, Scene.ownPlot(scene).delivery.center)
		ServerHarness.run(h, 0.4)

		expect(CartSteps.cage(h, scene.session) < cage).toBe(true)
	end)

	it("goes into nobody's pen in the zone of the neighbour", function()
		local scene = enter()
		local beastId = CartSteps.capture(h, scene.session)
		local held = h.ctx.Pen.countOf(scene.neighbour)

		Scene.put(scene, Scene.neighbourPlot(scene).delivery.center)
		ServerHarness.run(h, 1)

		expect(h.ctx.Trip.cargoOf(scene.session)).toEqual({ beastId })
		expect(h.ctx.Pen.countOf(scene.session)).toBe(0)
		expect(h.ctx.Pen.countOf(scene.neighbour)).toBe(held)
	end)
end)

describe("The coins on a pen", function()
	it("stay there while somebody else stands on the plate", function()
		local scene = enter({ beasts = PenSteps.beasts(3, "meadow_rare") })
		ServerHarness.run(h, 10)
		local before = coins(scene)
		-- There is something to take from each pen.
		expect(h.ctx.Pen.rateOf(scene.session) > 0).toBe(true)
		expect(h.ctx.Pen.rateOf(scene.neighbour) > 0).toBe(true)

		appearAt(scene, Scene.neighbourPlot(scene).plate.center)
		ServerHarness.run(h, 1)

		expect(coins(scene)).toEqual(before)
	end)
end)
