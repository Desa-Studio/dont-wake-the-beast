--!strict
-- Tests for Trip, the end of a trip: a beast whose bar reaches 0 gets away awake, a cancelled
-- trip takes the cargo away, and a player who leaves drops it asleep.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local SleepRules = require(ReplicatedStorage.Shared.Rules.SleepRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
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
-- Where the players stand, far from every plot, and the height of a beast on the ground.
local MEADOW = Vector3.new(0, 3, -200)
local GROUND = 1
-- A step a little longer than the check of Trip (0.2 s), so that it always runs one.
local CYCLE_SECONDS = 0.25

local h: Harness
local escaped: { string }
local ended: { TripTypes.EndReason }
local started: number
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

-- The player of `session` captures a new beast next to where they stand.
local function grab(harness: Harness, session: Session): string
	local position = assert(harness.ctx.Movement.positionOf(session), "expected a character")
	local beastId = harness.ctx.Beasts.spawn(SPECIES, position + Vector3.new(2, 0, 0))
	assert(
		ServerHarness.act(harness, session, "CaptureStart", { beastId = beastId }).ok,
		"expected the capture to go through"
	)
	harness.clock:advance(2)
	assert(
		ServerHarness.act(harness, session, "CaptureFinish", { beastId = beastId }).ok,
		"expected the capture to go through"
	)
	return beastId
end

-- The player `userId` enters next to a new beast and captures it.
local function carry(harness: Harness, userId: number): (Player, Session, string)
	local player, session = ServerHarness.enter(harness, userId, MEADOW)
	return player, session, grab(harness, session)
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

local function recordOf(beastId: string): Beast.Record
	return assert(h.ctx.Beasts.get(beastId), "expected the beast")
end

local function deliveryOf(plot: number): Vector3
	local center = WorldLayout.plot(plot).delivery.center
	return Vector3.new(center.x, 3, center.z)
end

local function listen()
	escaped, ended, started = {}, {}, 0
	local Trip = h.ctx.Trip
	Trip.BeastEscaped:Connect(function(_session: Session, beastId: string)
		table.insert(escaped, beastId)
	end)
	Trip.TripEnded:Connect(function(_session: Session, reason: TripTypes.EndReason)
		table.insert(ended, reason)
	end)
	Trip.TripStarted:Connect(function()
		started += 1
	end)
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	listen()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip escape", function()
	it(
		"leaves the beast loose and awake beside the way of the player when its bar reaches 0",
		function()
			local _, session, id = carry(h, 8000000001)
			ServerHarness.run(h, 100 / DRAIN)
			cycle()
			local record = recordOf(id)
			expect({ record.state, record.awake, record.lostBy }).toEqual({
				"Loose",
				true,
				8000000001,
			})
			-- Diagonally ahead: out of the body and out of the way of a player who walks on.
			local off = record.position - Vector3.new(MEADOW.X, GROUND, MEADOW.Z)
			expect(math.abs(off.Magnitude - Config.LooseDropStuds) < 0.001).toBe(true)
			expect(off.Z < -3 and math.abs(off.X) > 3).toBe(true)
			expect(h.ctx.Trip.cargoOf(session)).toEqual({})
			expect({ escaped, ended }).toEqual({ { id }, { "lost" } })
		end
	)

	it("escapes once when a bump and the drain empty the bar in the same check", function()
		local _, session, id = carry(h, 8000000001)
		barAt(h, session, 0.1)
		bump(session, "pothole")
		cycle()
		bump(session, "pothole")
		cycle()
		cycle()
		expect(escaped).toEqual({ id })
		expect(ended).toEqual({ "lost" })
	end)

	it("reports no escape for a beast that could not be let go, and counts it", function()
		local _, session, id = carry(h, 8000000001)
		h.ctx.Beasts.apply(id, "Cancelled")
		ServerHarness.run(h, 100 / DRAIN)
		cycle()
		expect({ escaped, ended, h.ctx.Trip.cargoOf(session) }).toEqual({ {}, {}, {} })
		expect(Log.counter("Trip", "release_failed")).toBe(1)
	end)
end)

describe("Trip end of a trip", function()
	it("cancel makes the cargo disappear without leaving it loose", function()
		local _, session, id = carry(h, 8000000001)
		h.ctx.Trip.cancel(session)
		expect(recordOf(id).state).toBe("Gone")
		expect(h.ctx.Trip.cargoOf(session)).toEqual({})
		expect(ended).toEqual({ "cancelled" })
	end)

	it(
		"a player who leaves with cargo leaves it loose and asleep, and the pen stays (E07)",
		function()
			local player, session = carry(h, 8000000001)
			h.ctx.Movement.teleport(session, CFrame.new(deliveryOf(1)))
			cycle()
			ServerHarness.moveTo(h, player, MEADOW)
			local second = grab(h, session)
			h.players:leave(player)
			expect({ recordOf(second).state, recordOf(second).awake }).toEqual({ "Loose", false })
			local saved = h.store:saved("Player_8000000001")
			expect(saved and #saved.beasts).toBe(1)
		end
	)

	it("drops the cargo where the player was last seen when the character is gone", function()
		local player, _, id = carry(h, 8000000001)
		ServerHarness.moveTo(h, player, MEADOW + Vector3.new(30, 0, 10))
		cycle()
		local character = assert(player.Character, "expected a character")
		character:Destroy()
		h.players:leave(player)
		expect(recordOf(id).position).toEqual(Vector3.new(MEADOW.X + 30, GROUND, MEADOW.Z + 10))
	end)

	it("starts a trip with the first beast and ends it when the cargo is empty again", function()
		local _, session = carry(h, 8000000001)
		expect(started).toBe(1)
		h.ctx.Movement.teleport(session, CFrame.new(deliveryOf(1)))
		cycle()
		expect(ended).toEqual({ "delivered" })
	end)
end)

describe("Trip escape, what others see", function()
	it("shows who lost the beast and that it is awake on its model", function()
		rebootWithWorld()
		local _, _, id = carry(h, 8000000001)
		ServerHarness.run(h, 100 / DRAIN)
		cycle()
		local model = assert(h.root:FindFirstChild(id, true), "expected the model")
		expect({ model:GetAttribute("LostBy"), model:GetAttribute("Awake") }).toEqual({
			8000000001,
			true,
		})
	end)

	it("lands facing the way its carrier did and runs away from them", function()
		rebootWithWorld()
		local player, _, id = carry(h, 8000000001)
		local character = assert(player.Character, "expected a character")
		character:PivotTo(CFrame.lookAlong(MEADOW, Vector3.xAxis))
		ServerHarness.run(h, 100 / DRAIN)
		cycle()
		local model = assert(h.root:FindFirstChild(id, true), "expected the model") :: Model
		expect(model:GetPivot().LookVector:Dot(Vector3.xAxis) > 0.999).toBe(true)

		ServerHarness.run(h, Config.LooseRiseSeconds + 1)
		expect(recordOf(id).position.X > MEADOW.X + 3).toBe(true)
	end)

	it("clears the mood of a beast that is no longer carried", function()
		rebootWithWorld()
		local _, session, id = carry(h, 8000000001)
		local model = assert(h.root:FindFirstChild(id, true), "expected the model")
		expect(model:GetAttribute("Mood")).toBe("Asleep")
		h.ctx.Trip.cancel(session)
		expect(model:GetAttribute("Mood")).toBeNil()
	end)
end)
