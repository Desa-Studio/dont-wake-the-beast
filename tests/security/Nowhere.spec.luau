--!strict
-- Tests for a character that is nowhere (E09): off the map, or at a place that is no place at all. The
-- engine keeps the characters of the players from it, as played on 2026-12-24; if one ever got there, it
-- would get nothing and break nothing for anybody.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Failures = require(ReplicatedStorage.Tests.security.Failures)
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

type Place = { read asked: Vector3, read given: Vector3 }

local NAN = 0 / 0
-- Where the engine puts what is asked to go to a place with no number or no end.
local DROPPED = Vector3.new(0, -1e6, 0)
-- The place asked for, and where the server then reads the character.
local PLACES: { [string]: Place } = {
	["no number"] = { asked = Vector3.new(NAN, NAN, NAN), given = DROPPED },
	["no number along x"] = { asked = Vector3.new(NAN, 3, -200), given = DROPPED },
	infinity = { asked = Vector3.new(math.huge, 3, -math.huge), given = DROPPED },
	["the other end of the world"] = {
		asked = Vector3.new(1e30, 3, 1e30),
		given = Vector3.new(1e30, 3, 1e30),
	},
	["under the map"] = { asked = Vector3.new(0, -400, -200), given = Vector3.new(0, -400, -200) },
}
local h: ServerHarness.Harness
local failures: { string }

-- The character of the attacker goes to `place`, and a few checks pass: fewer than those that cancel a trip.
local function goTo(scene: Scene, place: Place)
	h.ctx.Movement.teleport(scene.session, CFrame.new(place.asked))
	ServerHarness.run(h, 0.4)
	expect(h.ctx.Movement.positionOf(scene.session)).toEqual(place.given)
end

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	failures = Failures.listen(require(ReplicatedStorage.Shared.Infra.Log))
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A character that is nowhere", function()
	for name, place in PLACES do
		it(`gets nothing and breaks nothing with empty arms: {name}`, function()
			local scene = Scene.enter(h, {
				saved = { beasts = PenSteps.beasts(3, "meadow_rare") },
				arrange = Scene.none,
			})
			local sleeper = Scene.sleeper(scene)
			Scene.must(scene, "SprintSet", { on = true })
			goTo(scene, place)

			for action, args in
				{
					CaptureStart = { beastId = sleeper },
					TreadmillMount = {},
					CalmStart = { targetUserId = Scene.NEIGHBOUR },
				} :: { [string]: Scene.Args }
			do
				local answer = ServerHarness.act(h, scene.session, action, args)
				expect({ action, answer.ok }).toEqual({ action, false })
			end
			expect(h.ctx.Wallet.balanceOf(scene.session)).toBe(0)
			expect(failures).toEqual({})
		end)
	end
end)

describe("A character that is nowhere with a beast", function()
	for name, place in PLACES do
		it(`gets nothing and breaks nothing: {name}`, function()
			local scene = Scene.enter(h, { arrange = Scene.none })
			CartSteps.capture(h, scene.session)
			ServerHarness.run(h, 3)
			goTo(scene, place)
			expect(#h.ctx.Trip.cargoOf(scene.session)).toBe(1)

			ServerHarness.die(h, scene.player)
			ServerHarness.run(h, 12)

			expect(h.ctx.Trip.cargoOf(scene.session)).toEqual({})
			expect(h.ctx.Pen.countOf(scene.session)).toBe(0)
			expect(failures).toEqual({})
		end)

		it(`breaks nothing with a cart, nor when its player leaves: {name}`, function()
			local scene = Scene.enter(h, { saved = { rebirths = 2 }, arrange = Scene.none })
			CartSteps.capture(h, scene.session)
			CartSteps.untilAwake(h, scene.session, 1)
			goTo(scene, place)
			expect(#h.ctx.Trip.cargoOf(scene.session)).toBe(1)
			CartSteps.capture(h, scene.neighbour)

			h.players:leave(scene.player)
			ServerHarness.run(h, 12)

			expect(#h.ctx.Trip.cargoOf(scene.neighbour)).toBe(1)
			expect(failures).toEqual({})
		end)
	end
end)
