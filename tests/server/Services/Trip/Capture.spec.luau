--!strict
-- Tests for Trip, capture: a sleeping beast is captured by holding next to it, and loaded into
-- the player's arms.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local SPECIES = "meadow_common"
-- Where the test beasts sleep, far from every plot.
local MEADOW = Vector3.new(0, 3, -200)
-- Long enough for a check of the trip.
local CHECK_SECONDS = 0.2

local h: ServerHarness.Harness
local Beasts: Context.BeastsService
local Trip: Context.TripService
local clock: FakeClock.FakeClock
local loaded: { string }

local function enter(userId: number, position: Vector3): (Player, Session)
	return ServerHarness.enter(h, userId, position)
end

local function moveTo(player: Player, position: Vector3)
	ServerHarness.moveTo(h, player, position)
end

local function act(session: Session, name: string, args: Context.ActionArgs): Context.ActionResult
	return ServerHarness.act(h, session, name, args)
end

-- Lets the time of one check pass and runs the frame that makes it.
local function check()
	ServerHarness.step(h, CHECK_SECONDS)
end

-- Captures `beastId` for the player of `session`, who has to be standing next to it.
local function capture(session: Session, beastId: string)
	expect(act(session, "CaptureStart", { beastId = beastId }).ok).toBe(true)
	clock:advance(2)
	expect(act(session, "CaptureFinish", { beastId = beastId }).ok).toBe(true)
end

local function stateOf(beastId: string): string?
	local record = Beasts.get(beastId)
	return if record then record.state else nil
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Beasts, Trip, clock = h.ctx.Beasts, h.ctx.Trip, h.clock
	loaded = {}
	Trip.BeastLoaded:Connect(function(_session: Session, beastId: string)
		table.insert(loaded, beastId)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip capture", function()
	it("CaptureFinish loads the beast after 2 s of a valid CaptureStart", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))

		local started = act(session, "CaptureStart", { beastId = beastId })
		clock:advance(2)
		local finished = act(session, "CaptureFinish", { beastId = beastId })

		expect(started.ok).toBe(true)
		expect(finished.ok).toBe(true)
		expect(stateOf(beastId)).toBe("Carried")
		expect(Trip.cargoOf(session)).toEqual({ beastId })
		expect(loaded).toEqual({ beastId })
	end)

	it("CaptureFinish before 2 s is refused and the beast stays Sleeping", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))

		act(session, "CaptureStart", { beastId = beastId })
		clock:advance(1.9)
		local finished = act(session, "CaptureFinish", { beastId = beastId })

		expect(finished).toEqual({ ok = false, code = "too_soon" })
		expect(stateOf(beastId)).toBe("Sleeping")
		expect(Trip.cargoOf(session)).toEqual({})
	end)
end)

describe("Trip.isCapturing", function()
	it("says which beast somebody holds next to, until they let go or get it", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local other = Beasts.spawn(SPECIES, MEADOW + Vector3.new(0, 0, 6))
		local _, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))
		expect(Trip.isCapturing(beastId)).toBe(false)

		act(session, "CaptureStart", { beastId = beastId })
		expect(Trip.isCapturing(beastId)).toBe(true)
		expect(Trip.isCapturing(other)).toBe(false)

		act(session, "CaptureCancel", {})
		expect(Trip.isCapturing(beastId)).toBe(false)
	end)
end)

describe("Trip capture in progress", function()
	it("moving beyond 8 studs cancels the capture in progress", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))

		act(session, "CaptureStart", { beastId = beastId })
		moveTo(player, MEADOW + Vector3.new(9, 0, 0))
		check()
		moveTo(player, MEADOW + Vector3.new(5, 0, 0))
		clock:advance(2)
		local finished = act(session, "CaptureFinish", { beastId = beastId })

		expect(finished).toEqual({ ok = false, code = "no_capture" })
		expect(stateOf(beastId)).toBe("Sleeping")
	end)

	it("drops a capture whose player walked out of reach for a single frame", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))
		check()

		act(session, "CaptureStart", { beastId = beastId })
		moveTo(player, MEADOW + Vector3.new(9, 0, 0))
		ServerHarness.step(h, 1 / 60)
		moveTo(player, MEADOW + Vector3.new(5, 0, 0))
		clock:advance(2)

		expect(act(session, "CaptureFinish", { beastId = beastId }).ok).toBe(false)
	end)

	it("CaptureCancel drops the capture in progress", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))

		act(session, "CaptureStart", { beastId = beastId })
		expect(act(session, "CaptureCancel", {}).ok).toBe(true)
		clock:advance(2)

		expect(act(session, "CaptureFinish", { beastId = beastId })).toEqual({
			ok = false,
			code = "no_capture",
		})
	end)
end)

describe("Trip capture refusals", function()
	it("a second capture with a beast in arms is refused with no_room", function()
		local first = Beasts.spawn(SPECIES, MEADOW)
		local second = Beasts.spawn(SPECIES, MEADOW + Vector3.new(4, 0, 0))
		local _, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, first)

		local started = act(session, "CaptureStart", { beastId = second })

		expect(started).toEqual({ ok = false, code = "no_room" })
		expect(stateOf(second)).toBe("Sleeping")
	end)

	it("CaptureStart from 30 studs is refused with too_far, using the server position", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(30, 0, 0))

		local started = act(session, "CaptureStart", { beastId = beastId })

		expect(started).toEqual({ ok = false, code = "too_far" })
	end)

	it("measures the reach on the ground, whatever the height of the player", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(7, 6, 0))

		local started = act(session, "CaptureStart", { beastId = beastId })

		expect(started.ok).toBe(true)
	end)
end)

describe("Trip capture in a closed biome", function()
	it("refuses to capture in a biome that is not open", function()
		local beastId = Beasts.spawn("swamp_common", MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(5, 0, 0))

		local started = act(session, "CaptureStart", { beastId = beastId })
		clock:advance(2)
		local finished = act(session, "CaptureFinish", { beastId = beastId })

		expect(started).toEqual({ ok = false, code = "locked" })
		expect(finished).toEqual({ ok = false, code = "no_capture" })
		expect(stateOf(beastId)).toBe("Sleeping")

		h.ctx.Biomes.open(session, "Swamp")
		capture(session, beastId)
		expect(stateOf(beastId)).toBe("Carried")
	end)
end)

describe("Trip capture contested", function()
	it("refuses a beast that does not exist or that somebody already carries", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, first = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		local _, second = enter(8000000002, MEADOW + Vector3.new(-2, 0, 0))
		capture(first, beastId)

		expect(act(second, "CaptureStart", { beastId = beastId })).toEqual({
			ok = false,
			code = "not_available",
		})
		expect(act(second, "CaptureStart", { beastId = "no-such-beast" })).toEqual({
			ok = false,
			code = "not_available",
		})
	end)

	it("gives the beast to the first of two players who finish", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, first = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		local _, second = enter(8000000002, MEADOW + Vector3.new(-2, 0, 0))
		act(first, "CaptureStart", { beastId = beastId })
		act(second, "CaptureStart", { beastId = beastId })
		clock:advance(2)

		expect(act(first, "CaptureFinish", { beastId = beastId }).ok).toBe(true)
		expect(act(second, "CaptureFinish", { beastId = beastId })).toEqual({
			ok = false,
			code = "not_available",
		})
		expect(Trip.cargoOf(second)).toEqual({})
	end)
end)
