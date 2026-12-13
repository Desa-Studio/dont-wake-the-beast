--!strict
-- Tests for Trip, mutations: a beast's mutation travels with it from the world to the arms and
-- the pen, shows on its model the whole way, and is lost with it (decision D67).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local SPECIES = "meadow_common"
-- Where the players stand, far from every plot and from the beasts of Meadow's spots.
local SPOT = Vector3.new(60, 3, -200)
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25
-- Far more checks than a Common needs to wake up from a full bar.
local MAX_CYCLES = 400
local A, B = 8000000001, 8000000002

local h: ServerHarness.Harness

local function act(session: Session, name: string, beastId: string): boolean
	return ServerHarness.act(h, session, name, { beastId = beastId }).ok
end

-- The player `userId` enters at SPOT and captures a Golden beast lying next to them.
local function carryGolden(userId: number): (Player, Session, string)
	local player, session = ServerHarness.enter(h, userId, SPOT)
	local beastId = h.ctx.Beasts.spawn(SPECIES, SPOT + Vector3.new(0, 0, 2), "Golden")
	assert(act(session, "CaptureStart", beastId), "expected the capture to start")
	h.clock:advance(Config.CaptureHoldSeconds)
	assert(act(session, "CaptureFinish", beastId), "expected the capture to finish")
	return player, session, beastId
end

-- The mutation the model of `beastId` shows to every client, or nil.
local function shownMutation(beastId: string): unknown
	local model = assert(h.root:FindFirstChild(beastId, true), "expected the beast's model")
	return model:GetAttribute("Mutation")
end

local function mutationOf(beastId: string): string?
	local record = assert(h.ctx.Beasts.get(beastId), "expected the beast")
	return record.mutation
end

-- The player of `session` walks into their own delivery zone and the server sees it.
local function deliver(player: Player, session: Session)
	local plot = assert(h.ctx.World.plotOf(session), "expected a plot")
	local center = WorldLayout.plot(plot).delivery.center
	ServerHarness.moveTo(h, player, Vector3.new(center.x, 3, center.z))
	ServerHarness.step(h, CYCLE_SECONDS)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip mutations", function()
	it("a Golden beast keeps Golden in the arms and in the pen", function()
		local player, session, beastId = carryGolden(A)
		expect({ mutationOf(beastId), shownMutation(beastId) }).toEqual({ "Golden", "Golden" })

		deliver(player, session)

		expect(ServerHarness.lastState(h, player, "pen")).toEqual({
			{ species = SPECIES, mutation = "Golden" },
		})
	end)

	it("a caught loose beast keeps its mutation", function()
		local playerA, _, beastId = carryGolden(A)
		ServerHarness.die(h, playerA)
		local playerB, b = ServerHarness.enter(h, B, SPOT + Vector3.new(4, 0, 0))
		assert(act(b, "CaptureStart", beastId), "expected the catch to start")
		h.clock:advance(Config.LooseHoldSeconds)
		assert(act(b, "CaptureFinish", beastId), "expected the catch to finish")
		expect({ mutationOf(beastId), shownMutation(beastId) }).toEqual({ "Golden", "Golden" })

		deliver(playerB, b)

		expect(ServerHarness.lastState(h, playerB, "pen")).toEqual({
			{ species = SPECIES, mutation = "Golden" },
		})
	end)

	it("a beast that escapes and expires takes its mutation with it", function()
		local player, session, beastId = carryGolden(A)
		for _ = 1, MAX_CYCLES do
			if #h.ctx.Trip.cargoOf(session) == 0 then
				break
			end
			ServerHarness.step(h, CYCLE_SECONDS)
		end
		expect({ mutationOf(beastId), shownMutation(beastId) }).toEqual({ "Golden", "Golden" })

		ServerHarness.run(h, Config.LooseSeconds + Config.RecordKeepSeconds + 1)

		expect(h.ctx.Beasts.get(beastId)).toBeNil()
		expect(h.root:FindFirstChild(beastId, true)).toBeNil()
		expect(#assert(session.profile, "expected a profile").beasts).toBe(0)
		expect(ServerHarness.lastState(h, player, "pen") or {}).toEqual({})
	end)
end)
