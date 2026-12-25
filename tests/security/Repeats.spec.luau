--!strict
-- Tests for a request that arrives twice with the same opId (E09): the same answer, a single effect.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Actions = require(ReplicatedStorage.Shared.Infra.Net.Actions)
local GoodRequests = require(ReplicatedStorage.Tests.security.GoodRequests)
local Scene = require(ReplicatedStorage.Tests.security.Scene)
local Snapshot = require(ReplicatedStorage.Tests.security.Snapshot)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local GOOD = GoodRequests.byAction
-- The hold in progress is kept by nobody a snapshot can ask: it has a test of its own.
local UNSEEN = "CaptureStart"

local h: ServerHarness.Harness

beforeEach(function()
	-- As in Mayhem.spec: a long run without yielding is stopped.
	task.wait()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A request that arrives twice", function()
	for name, setup in GOOD do
		it(`gives {name} the same answer and a single effect`, function()
			local scene = Scene.enter(h, setup)
			local args = setup.arrange(scene)
			local before = Snapshot.of(h)

			local first = h.ctx.NetRouter.dispatch(scene.session, name, args, "twice")
			local after, writes = Snapshot.of(h), Snapshot.listen(h)
			local second = h.ctx.NetRouter.dispatch(scene.session, name, args, "twice")

			expect(first.ok).toBe(true)
			if name ~= UNSEEN then
				expect(after).never.toEqual(before)
			end
			expect(second).toEqual(first)
			expect(Snapshot.of(h)).toEqual(after)
			expect(writes).toEqual({})
		end)
	end

	it("is tried with every action that changes something", function()
		for name, action in Actions do
			expect({ name, GOOD[name] ~= nil }).toEqual({ name, action.mutating })
		end
	end)
end)

describe("A repeat that arrives late", function()
	it("does not bring back a setting that changed since", function()
		local scene = Scene.enter(h, GOOD.SetSettings)
		local dispatch = h.ctx.NetRouter.dispatch
		dispatch(scene.session, "SetSettings", { music = false }, "off")
		dispatch(scene.session, "SetSettings", { music = true }, "on")

		dispatch(scene.session, "SetSettings", { music = false }, "off")

		expect(assert(scene.session.profile).settings.music).toBe(true)
	end)

	it("does not start a hold over again", function()
		local scene = Scene.enter(h, GOOD.CaptureStart)
		local args = { beastId = Scene.sleeper(scene) }
		local dispatch = h.ctx.NetRouter.dispatch
		dispatch(scene.session, "CaptureStart", args, "hold")
		h.clock:advance(TripConfig.CaptureHoldSeconds / 2)

		dispatch(scene.session, "CaptureStart", args, "hold")
		h.clock:advance(TripConfig.CaptureHoldSeconds / 2)

		expect(ServerHarness.act(h, scene.session, "CaptureFinish", args).ok).toBe(true)
	end)
end)
