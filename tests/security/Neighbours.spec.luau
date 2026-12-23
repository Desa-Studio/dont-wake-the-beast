--!strict
-- Tests for what a player does to another by playing (invariant 4): nothing. The attacks, which the
-- server refuses, are in Authority.spec; here the server takes every request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local GoodRequests = require(ReplicatedStorage.Tests.security.GoodRequests)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local Snapshot = require(ReplicatedStorage.Tests.security.Snapshot)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- Sends the good request `name` and expects the neighbour as they were, and nothing told to them.
local function expectUntouched(scene: Scene.Scene, name: string, args: Scene.Args)
	local id = scene.neighbour.userId
	local before, writes = Snapshot.of(h).players[id], Snapshot.listen(h)

	local answer = ServerHarness.act(h, scene.session, name, args)

	expect(answer.ok).toBe(true)
	expect(Snapshot.of(h).players[id]).toEqual(before)
	for _, write in writes do
		expect(string.find(write, tostring(id), 1, true)).toBeNil()
	end
end

describe("What a player does", function()
	for name, setup in GoodRequests.byAction do
		it(`{name} leaves the trip of a neighbour as it was`, function()
			local scene = Scene.enter(h, setup)
			local args = setup.arrange(scene)
			CartSteps.capture(h, scene.neighbour)
			expect(#h.ctx.Trip.cargoOf(scene.neighbour)).toBe(1)

			expectUntouched(scene, name, args)
		end)

		it(`{name} leaves the training of a neighbour as it was`, function()
			local scene = Scene.enter(h, setup)
			local args = setup.arrange(scene)
			local treadmill = Scene.neighbourPlot(scene).treadmill
			CartSteps.teleport(h, scene.neighbour, Vector3.new(treadmill.x, 3, treadmill.z))
			expect(ServerHarness.act(h, scene.neighbour, "TreadmillMount", {}).ok).toBe(true)

			expectUntouched(scene, name, args)
		end)
	end
end)
