--!strict
-- Tests for Trip, a capture asked for on the run: the server has who presses a little behind, and waits for them
-- to get to the beast (spec 012, AO).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Where the test beast sleeps, far from every plot.
local MEADOW = Vector3.new(0, 3, -200)
local FRAME_SECONDS = 1 / 60

local h: ServerHarness.Harness
local beastId: string
local player: Player, session: Context.Session

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	beastId = h.ctx.Beasts.spawn("meadow_common", MEADOW)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

local function stand(studs: number)
	ServerHarness.moveTo(h, player, MEADOW + Vector3.new(studs, 0, 0))
end

-- A player who goes at `pace` presses Capture beside the beast, `gap` studs from it for the server.
local function press(pace: number, gap: number): Context.ActionResult
	player, session = ServerHarness.enter(h, 8000000001, MEADOW)
	stand(gap)
	h.ctx.Movement.setWalkFactor(session, pace / MovementConfig.BaseWalkSpeed)
	return ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
end

local function finish(): Context.ActionResult
	h.clock:advance(TripConfig.CaptureHoldSeconds)
	return ServerHarness.act(h, session, "CaptureFinish", { beastId = beastId })
end

describe("Trip capture asked for on the run", function()
	it("begins and gets the beast at 45 studs a second", function()
		expect(press(45, 17)).toEqual({ ok = true, value = true })
		ServerHarness.step(h, FRAME_SECONDS)
		stand(5)
		ServerHarness.step(h, FRAME_SECONDS)
		expect(finish().ok).toBe(true)
	end)

	it("begins at the pace of a new player", function()
		expect(press(14, 11).ok).toBe(true)
	end)

	it("is not from farther than what the delay explains", function()
		local reach = TripConfig.CaptureDistance + 14 * TripConfig.LagSeconds
		expect(press(14, reach + 1)).toEqual({ ok = false, code = "too_far" })
	end)

	it("is not from under the map", function()
		player, session = ServerHarness.enter(h, 8000000001, MEADOW)
		ServerHarness.moveTo(h, player, MEADOW + Vector3.new(9, -400, 0))
		local answer = ServerHarness.act(h, session, "CaptureStart", { beastId = beastId })
		expect(answer).toEqual({ ok = false, code = "too_far" })
	end)
end)

describe("Trip capture asked for on the run, before they get there", function()
	it("waits only as long as the delay for who does not get there", function()
		expect(press(45, 17).ok).toBe(true)
		ServerHarness.step(h, TripConfig.LagSeconds + 0.1)
		stand(5)
		expect(finish()).toEqual({ ok = false, code = "no_capture" })
	end)

	it("holds no beast for nobody else until they are beside it", function()
		expect(press(45, 17).ok).toBe(true)
		expect(h.ctx.Trip.isCapturing(beastId)).toBe(false)
		stand(5)
		ServerHarness.step(h, FRAME_SECONDS)
		expect(h.ctx.Trip.isCapturing(beastId)).toBe(true)
	end)

	it("ends as soon as who got there leaves", function()
		expect(press(45, 17).ok).toBe(true)
		stand(5)
		ServerHarness.step(h, FRAME_SECONDS)
		stand(9)
		ServerHarness.step(h, FRAME_SECONDS)
		expect(h.ctx.Trip.isCapturing(beastId)).toBe(false)
	end)

	it("gives no beast from out of reach", function()
		expect(press(45, 17).ok).toBe(true)
		expect(finish()).toEqual({ ok = false, code = "too_far" })
	end)
end)
