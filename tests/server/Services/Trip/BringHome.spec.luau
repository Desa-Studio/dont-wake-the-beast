--!strict
-- Tests for Trip.bringHome, the shortcut of DevTools: a wild beast goes through the arms and the
-- delivery of its player as if they had captured it and walked home, or nothing changes at all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local A = 8000000001
local COMMON, UNCOMMON = "meadow_common", "meadow_uncommon"
-- Far from every plot and from whoever brings the beasts home.
local FAR = Vector3.new(60, 1, -200)
local CHECK_SECONDS = 0.2

local h: ServerHarness.Harness
local Beasts: Context.BeastsService
local Trip: Context.TripService
-- What Trip told its peers, in order.
local told: { string }

local function stateOf(beastId: string): string?
	local record = Beasts.get(beastId)
	return if record then record.state else nil
end

-- What a refused bringHome must leave as it was.
local function pictureOf(session: Session): { unknown }
	return {
		Trip.cargoOf(session),
		h.ctx.Pen.entriesOf(session),
		h.ctx.Wallet.balanceOf(session),
		Trip.calmChargesOf(session),
	}
end

-- Expects bringHome to refuse `beastId` and to change nothing.
local function expectRefused(session: Session, beastId: string)
	local before, state = pictureOf(session), stateOf(beastId)
	table.clear(told)

	expect(Trip.bringHome(session, beastId)).toBe(false)

	expect(pictureOf(session)).toEqual(before)
	expect(stateOf(beastId)).toBe(state)
	expect(told).toEqual({})
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Beasts, Trip = h.ctx.Beasts, h.ctx.Trip
	told = {}
	Trip.TripStarted:Connect(function()
		table.insert(told, "started")
	end)
	Trip.BeastLoaded:Connect(function(_session: Session, beastId: string)
		table.insert(told, `loaded {beastId}`)
	end)
	Trip.BeastDelivered:Connect(function(_session: Session, beastId: string)
		table.insert(told, `delivered {beastId}`)
	end)
	Trip.TripEnded:Connect(function(_session: Session, reason: TripTypes.EndReason)
		table.insert(told, `ended {reason}`)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip.bringHome", function()
	it("loads a wild beast and delivers it, as a capture and a walk home do", function()
		local player, session = PenSteps.seeded(h, A, {})
		local beastId = Beasts.spawn(UNCOMMON, FAR, "Golden")

		expect(Trip.bringHome(session, beastId)).toBe(true)
		ServerHarness.run(h, CHECK_SECONDS)

		expect(told).toEqual({
			"started",
			`loaded {beastId}`,
			`delivered {beastId}`,
			"ended delivered",
		})
		expect({ stateOf(beastId), #Trip.cargoOf(session) }).toEqual({ "Penned", 0 })
		local pen = { { species = UNCOMMON, mutation = "Golden" } }
		expect(ServerHarness.lastState(h, player, "pen")).toEqual(pen)
		expect(PenSteps.saved(h, A).beasts).toEqual(pen)
	end)

	it("brings several home in the same frame, one trip each", function()
		local _, session = PenSteps.seeded(h, A, {})
		for _ = 1, 4 do
			expect(Trip.bringHome(session, Beasts.spawn(COMMON, FAR))).toBe(true)
		end

		expect(h.ctx.Pen.entriesOf(session)).toEqual(PenSteps.beasts(4, COMMON))
		expect(#told).toBe(16)
	end)

	it("does not leave the next beast they carry held as if they were still at home", function()
		local player, session = PenSteps.seeded(h, A, {})
		Trip.bringHome(session, Beasts.spawn(COMMON, FAR))
		ServerHarness.run(h, CHECK_SECONDS)

		PenSteps.carry(h, player, session)

		expect(Trip.metersOf(session)[1].rate > 0).toBe(true)
	end)
end)

describe("Trip.bringHome refused", function()
	it("changes nothing for a player who already carries", function()
		local player, session = PenSteps.seeded(h, A, {})
		PenSteps.carry(h, player, session)

		expectRefused(session, Beasts.spawn(COMMON, FAR))
	end)

	it("changes nothing with a full pen", function()
		local _, session = PenSteps.seeded(h, A, { beasts = PenSteps.beasts(10, COMMON) })

		expectRefused(session, Beasts.spawn(COMMON, FAR))
	end)

	it("changes nothing for a beast that is not wild or that nobody has", function()
		local _, session = PenSteps.seeded(h, A, {})
		local taken = Beasts.spawn(COMMON, FAR)
		Beasts.apply(taken, "Captured")

		expectRefused(session, taken)
		expectRefused(session, "beast-unknown")
	end)

	it("changes nothing for a beast of a biome that is closed to the player", function()
		local _, session = PenSteps.seeded(h, A, {})

		expectRefused(session, Beasts.spawn("swamp_common", FAR))
	end)

	it("changes nothing for a dead player", function()
		local player, session = PenSteps.seeded(h, A, {})
		ServerHarness.die(h, player)

		expectRefused(session, Beasts.spawn(COMMON, FAR))
	end)
end)
