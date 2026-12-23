--!strict
-- Tests for Trip, sleep bars: the bar of each carried beast falls with time at its species'
-- drain, hazards take from it, and its mood shows on the beast's model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Harness = ServerHarness.Harness
type Session = Context.Session

local SPECIES = "meadow_common"
local DRAIN = BeastRegistry.get(SPECIES).sleepDrain
-- Where the players stand, far from every plot.
local MEADOW = Vector3.new(0, 3, -200)
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25

local h: Harness

-- The player `userId` enters next to a new beast and captures it.
local function carry(harness: Harness, userId: number): (Player, Session, string)
	local player, session = ServerHarness.enter(harness, userId, MEADOW)
	local beastId = harness.ctx.Beasts.spawn(SPECIES, MEADOW + Vector3.new(2, 0, 0))
	assert(
		ServerHarness.act(harness, session, "CaptureStart", { beastId = beastId }).ok,
		"expected the capture to go through"
	)
	harness.clock:advance(2)
	assert(
		ServerHarness.act(harness, session, "CaptureFinish", { beastId = beastId }).ok,
		"expected the capture to go through"
	)
	return player, session, beastId
end

-- The first bar the player of `session` carries, at the harness's time.
local function meter(session: Session): number
	return SleepRules.meterAt(h.ctx.Trip.metersOf(session)[1], h.clock:now())
end

-- Runs the harness until the lowest bar of `session` is `value`.
local function barAt(harness: Harness, session: Session, value: number)
	ServerHarness.run(
		harness,
		(meter(session) - value) / harness.ctx.Trip.metersOf(session)[1].rate
	)
end

-- The player of `session` runs into `kind`.
local function bump(session: Session, kind: TripTypes.Hazard)
	h.ctx.Hazards.Bumped:Fire(session, kind)
end

-- Boots again with a world, for what shows on the beasts' models.
local function rebootWithWorld()
	ServerHarness.destroy(h)
	jest.resetModules()
	h = ServerHarness.boot({ world = true })
end

local function cycle()
	ServerHarness.step(h, CYCLE_SECONDS)
end

local function deliveryOf(plot: number): Vector3
	local center = WorldLayout.plot(plot).delivery.center
	return Vector3.new(center.x, 3, center.z)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip sleep bar", function()
	it("loads a captured beast with Sleep 100 falling at its species' drain", function()
		local player, _, id = carry(h, 8000000001)
		ServerHarness.step(h, 0)
		expect(ServerHarness.lastState(h, player, "trip")).toEqual({
			{ id = id, species = SPECIES, value = 100, at = 1002, rate = DRAIN },
		})
	end)

	it("a new player walking home without bumps arrives with a Common asleep (E02)", function()
		local _, session, id = carry(h, 8000000001)
		local escaped = 0
		h.ctx.Trip.BeastEscaped:Connect(function()
			escaped += 1
		end)
		ServerHarness.run(h, 20)
		h.ctx.Movement.teleport(session, CFrame.new(deliveryOf(1)))
		cycle()
		local record = h.ctx.Beasts.get(id)
		expect(record and record.state).toBe("Penned")
		expect(escaped).toBe(0)
		expect(session.profile and #session.profile.beasts).toBe(1)
	end)
end)

describe("Trip sleep bar and hazards", function()
	it("a pothole takes 8, and 16 while sprinting", function()
		local _, session = carry(h, 8000000001)
		bump(session, "pothole")
		expect(h.ctx.Trip.metersOf(session)[1].value).toBe(100 - 8)
		h.ctx.Movement.setSprint(session, true)
		bump(session, "pothole")
		expect(h.ctx.Trip.metersOf(session)[1].value).toBe(76)
	end)

	it("sprinting through four potholes on the way home leaves a Common restless (E03)", function()
		local _, session = carry(h, 8000000001)
		ServerHarness.run(h, 10)
		h.ctx.Movement.setSprint(session, true)
		for _ = 1, 4 do
			bump(session, "pothole")
		end
		expect(meter(session)).toBeCloseTo(18)
		expect(SleepRules.stateOf(meter(session))).toBe("Restless")
		expect(h.ctx.Trip.loadOf(session).restless).toBe(true)
	end)

	it("publishes the bar only when it changes", function()
		local player, session = carry(h, 8000000001)
		ServerHarness.step(h, 0)
		local count = ServerHarness.stateCount(h, player, "trip")
		ServerHarness.run(h, 5)
		expect(ServerHarness.stateCount(h, player, "trip")).toBe(count)
		bump(session, "rock")
		ServerHarness.step(h, 0)
		expect(ServerHarness.stateCount(h, player, "trip")).toBe(count + 1)
	end)
end)

describe("Trip sleep bar, what others see", function()
	it("marks the model Restless when its bar reaches 30", function()
		rebootWithWorld()
		local _, session, id = carry(h, 8000000001)
		barAt(h, session, 30)
		cycle()
		local model = h.root:FindFirstChild(id, true)
		expect(model and model:GetAttribute("Mood")).toBe("Restless")
	end)

	it("sends a bump notice to whoever bumps with cargo", function()
		local player, session = carry(h, 8000000001)
		local idle, empty = ServerHarness.enter(h, 8000000002, MEADOW)
		bump(session, "pothole")
		bump(empty, "pothole")
		local notices = h.notices[player]
		expect(notices[#notices]).toEqual({ kind = "bump", hazard = "pothole" })
		expect(h.notices[idle]).toBeNil()
	end)

	it("weighs the cargo by the weight of its species", function()
		local _, session = carry(h, 8000000001)
		expect(h.ctx.Trip.loadOf(session)).toEqual({
			weight = BeastRegistry.get(SPECIES).weight,
			restless = false,
		})
	end)
end)
