--!strict
-- Tests for Trip, delivery: a beast in the player's arms goes into the pen when the player walks
-- into the delivery zone of their own plot, and is left loose when its carrier leaves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)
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
-- The height at which a beast rests on the ground.
local MEADOW_GROUND = 1
-- The time between two looks at the zones.
local CHECK_SECONDS = MovementConfig.ZoneCheckSeconds

local h: ServerHarness.Harness
local Beasts: Context.BeastsService
local Trip: Context.TripService
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local clock: FakeClock.FakeClock
local frame: Packages.Signal<number>
local delivered: { string }
local Log: typeof(require(ReplicatedStorage.Shared.Infra.Log))

local function enter(userId: number, position: Vector3): (Player, Session)
	return ServerHarness.enter(h, userId, position)
end

-- Puts `player` there as the server does on purpose: nothing is delivered after a jump that no walk
-- explains (Movement.hasWalked).
local function moveTo(player: Player, position: Vector3)
	local session = assert(h.ctx.PlayerSession.get(player), "expected a session")
	h.ctx.Movement.teleport(session, CFrame.new(position))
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

local function carrierOf(beastId: string): number?
	local record = Beasts.get(beastId)
	return if record then record.carrier else nil
end

local function deliveryOf(plot: number): Vector3
	local center = WorldLayout.plot(plot).delivery.center
	return Vector3.new(center.x, 3, center.z)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
	Log = require(ReplicatedStorage.Shared.Infra.Log)
	Beasts, Trip = h.ctx.Beasts, h.ctx.Trip
	players, store, clock, frame = h.players, h.store, h.clock, h.frame
	delivered = {}
	Trip.BeastDelivered:Connect(function(_session: Session, beastId: string)
		table.insert(delivered, beastId)
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Trip delivery", function()
	it(
		"entering the own delivery zone with a beast moves it to the profile and fires BeastDelivered",
		function()
			local beastId = Beasts.spawn(SPECIES, MEADOW)
			local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
			capture(session, beastId)

			moveTo(player, deliveryOf(1))
			check()

			local profile = session.profile
			expect(profile and profile.beasts).toEqual({ { species = SPECIES } })
			expect(delivered).toEqual({ beastId })
			-- Delivering asks for a save at once.
			local saved = store:saved("Player_8000000001")
			expect(saved and saved.beasts).toEqual({ { species = SPECIES } })
		end
	)

	it("entering another player's delivery zone delivers nothing", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		enter(8000000002, MEADOW + Vector3.new(30, 0, 0))
		capture(session, beastId)

		moveTo(player, deliveryOf(2))
		check()

		local profile = session.profile
		expect(profile and profile.beasts).toEqual({})
		expect(delivered).toEqual({})
		expect(Trip.cargoOf(session)).toEqual({ beastId })
	end)
end)

describe("Trip delivery aftermath", function()
	it("a delivered beast is Penned and is no longer in the cargo", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)

		moveTo(player, deliveryOf(1))
		check()

		expect(stateOf(beastId)).toBe("Penned")
		expect(Trip.cargoOf(session)).toEqual({})
	end)

	it("does not look at the zones before their time", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)
		check()

		moveTo(player, deliveryOf(1))
		clock:advance(CHECK_SECONDS / 2)
		frame:Fire(1 / 60)

		expect(delivered).toEqual({})
	end)
end)

describe("Trip delivery bookkeeping", function()
	it("publishes the pen with a copy of each entry", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)
		moveTo(player, deliveryOf(1))
		check()
		check()
		-- Reason: the pen the harness's transport took is the list Trip published.
		local pen = ServerHarness.lastState(h, player, "pen") :: { unknown }
		local profile = assert(session.profile, "expected the profile")
		expect(pen[1]).toEqual(profile.beasts[1])
		expect(pen[1]).never.toBe(profile.beasts[1])
	end)

	it("counts a delivery whose save could not start", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)
		local stored = assert(store:active("Player_8000000001"), "expected an open profile")
		stored.IsActive = function()
			return false
		end
		moveTo(player, deliveryOf(1))
		check()
		expect(Log.counter("Trip", "save_failed")).toBe(1)
	end)
end)

describe("Trip delivery zone, beyond the pen", function()
	it("counts a beast that could not go into the pen and empties the arms", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)
		Beasts.apply(beastId, "Cancelled")
		moveTo(player, deliveryOf(1))
		check()
		expect({ Trip.cargoOf(session), delivered }).toEqual({ {}, {} })
		expect(Log.counter("Trip", "deliver_failed")).toBe(1)
	end)

	it("refills Calm charges in the own delivery zone and not in another player's", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		enter(8000000002, MEADOW + Vector3.new(30, 0, 0))
		capture(session, beastId)
		ServerHarness.run(h, 5)
		expect(act(session, "CalmStart", {}).ok).toBe(true)
		ServerHarness.run(h, 2.5)
		moveTo(player, deliveryOf(2))
		check()
		expect(Trip.calmChargesOf(session)).toBe(1)
		moveTo(player, deliveryOf(1))
		check()
		expect(Trip.calmChargesOf(session)).toBe(2)
	end)
end)

describe("Trip when a player leaves", function()
	it("leaves a carried beast loose on the ground where the player was", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)
		moveTo(player, Vector3.new(20, 3, -150))

		players:leave(player)

		expect(stateOf(beastId)).toBe("Loose")
		expect(Trip.cargoOf(session)).toEqual({})
		local record = Beasts.get(beastId)
		assert(record, "expected the beast")
		expect(record.position.X).toBe(20)
		expect(record.position.Z).toBe(-150)
		-- On the ground, like the beasts that sleep, not at the height of the player's chest.
		expect(record.position.Y).toBe(MEADOW_GROUND)
	end)

	it("lets another player catch the loose beast, with the shorter hold", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local leaver, leaving = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(leaving, beastId)
		players:leave(leaver)
		local _, session = enter(8000000002, MEADOW + Vector3.new(4, 0, 0))

		expect(act(session, "CaptureStart", { beastId = beastId }).ok).toBe(true)
		clock:advance(1.5)
		local finished = act(session, "CaptureFinish", { beastId = beastId })

		expect(finished.ok).toBe(true)
		expect(stateOf(beastId)).toBe("Carried")
		expect(Trip.cargoOf(session)).toEqual({ beastId })
	end)
end)

describe("Trip carrier", function()
	it("names the player as the carrier of the beast they load", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))

		capture(session, beastId)

		expect(carrierOf(beastId)).toBe(8000000001)
	end)

	it("leaves the beast with no carrier once it is delivered", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)

		moveTo(player, deliveryOf(1))
		check()

		expect(stateOf(beastId)).toBe("Penned")
		expect(carrierOf(beastId)).toBeNil()
	end)

	it("leaves the beast with no carrier when its carrier leaves the game", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local player, session = enter(8000000001, MEADOW + Vector3.new(2, 0, 0))
		capture(session, beastId)

		players:leave(player)

		expect(stateOf(beastId)).toBe("Loose")
		expect(carrierOf(beastId)).toBeNil()
	end)
end)
