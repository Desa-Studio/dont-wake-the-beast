--!strict
-- Tests for what the shop changes in the other services: the ladder on the treadmill (E17) and Auto
-- Collect on the pen (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(script.Parent.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- A player with `speedStep` steps of the ladder who gets on their treadmill.
local function trainee(speedStep: number): (Player, Session)
	local player, session = PenSteps.seeded(h, A, { speedStep = speedStep })
	local index = assert(h.ctx.World.plotOf(session), "expected a plot")
	local belt = WorldLayout.plot(index).treadmill
	ServerHarness.moveTo(h, player, Vector3.new(belt.x, 3, belt.z))
	assert(ServerHarness.act(h, session, "TreadmillMount", {}).ok, "expected a training")
	return player, session
end

-- How fast the client of `player` was told that they train.
local function rateOf(player: Player): number
	ServerHarness.step(h, 0.2)
	-- Reason: Treadmill publishes a Types/Progress.Training under this key.
	return (ServerHarness.lastState(h, player, "training") :: any).rate
end

describe("The Speed ladder", function()
	it("trains four times as fast with x4", function()
		expect(rateOf(trainee(0))).toBe(5)
		h.players:leave(h.players:GetPlayers()[1])

		expect(rateOf(trainee(2))).toBe(20)
	end)

	it("credits a minute at x256, the last step", function()
		local _, session = trainee(8)

		ServerHarness.run(h, 60)
		ServerHarness.act(h, session, "TreadmillDismount", {})

		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(76800)
	end)

	it("credits what was trained before the purchase at the old rate", function()
		local _, session = trainee(1)
		ServerHarness.run(h, 10)

		ShopSteps.receipt(h, session, "SpeedX4", "r1")
		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(100)
		ServerHarness.run(h, 10)
		ServerHarness.act(h, session, "TreadmillDismount", {})

		expect(h.ctx.Treadmill.speedOf(session)).toBeCloseTo(300)
	end)
end)

-- When each collect happened, from now on.
local function collects(): { number }
	local times: { number } = {}
	h.ctx.Pen.Collected:Connect(function()
		table.insert(times, h.clock:now())
	end)
	return times
end

-- A player off the plate whose pen makes 20 coins a second.
local function enter(): (Player, Session)
	return PenSteps.seeded(h, A, { beasts = PenSteps.beasts(1, "meadow_epic") })
end

describe("Auto Collect", function()
	it("collects every 3 s without the plate", function()
		h.marketplace:sell("AutoCollect")
		h.marketplace:own(A, "AutoCollect", true)
		local times = collects()
		local _, session = enter()

		ServerHarness.run(h, 10)

		expect(#times).toBe(4)
		for index = 2, #times do
			expect(times[index] - times[index - 1]).toBeCloseTo(3, 0)
		end
		expect(ShopSteps.profileOf(session).coins > 150).toBe(true)
	end)

	it("still collects on the plate at its own pace", function()
		h.marketplace:sell("AutoCollect")
		h.marketplace:own(A, "AutoCollect", true)
		local player = enter()
		ServerHarness.run(h, 1)
		local times = collects()

		PenSteps.onPlate(h, player)

		expect(#times).toBe(1)
	end)

	it("still collects on the plate without the pass", function()
		h.marketplace:sell("AutoCollect")
		local times = collects()
		local player = enter()
		ServerHarness.run(h, 10)
		expect(#times).toBe(0)

		PenSteps.onPlate(h, player)

		expect(#times).toBe(1)
	end)
end)
