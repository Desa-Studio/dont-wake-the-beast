--!strict
-- Tests for Trip: a sleeping beast is captured by holding, travels in the player's arms and
-- goes into the pen when the player walks into the delivery zone of their own plot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require(ReplicatedStorage.Packages.Signal)
local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeProfileStore = require(ReplicatedStorage.Tests.fakes.FakeProfileStore)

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
-- The delivery check runs five times per second.
local CHECK_SECONDS = 0.2

local Beasts: Context.BeastsService
local NetRouter: Context.NetRouterService
local PlayerSession: Context.PlayerSessionService
local Trip: Context.TripService
local players: FakePlayers.FakePlayers
local store: FakeProfileStore.FakeProfileStore
local clock: FakeClock.FakeClock
local frame: Packages.Signal<number>
local loaded: { string }
local delivered: { string }
local operations = 0

local function boot()
	local Services = ServerScriptService.Server.Services
	-- The boot order of Main.
	local modules = {
		PlayerSession,
		NetRouter,
		require(ReplicatedStorage.Shared.Infra.PlayerStateSync),
		require(Services.Persistence),
		require(Services.Movement),
		require(Services.World),
		Beasts,
		Trip,
	}
	Lifecycle.run(modules, {
		players = players:asService(),
		clock = function()
			return clock:now()
		end,
		frame = frame,
		net = { onAction = function() end, sendState = function() end, sendNotice = function() end },
		profileStore = store:asStore(),
	})
end

-- A player in the game with a loaded profile and a character standing at `position`.
local function enter(userId: number, position: Vector3): (Player, Session)
	local player = players:join(userId)
	store:answer()
	players:spawn(player)
	local session = PlayerSession.get(player)
	assert(session and session.state == "ready", "expected a ready session")
	local character = player.Character
	assert(character, "expected a character")
	character:PivotTo(CFrame.new(position))
	return player, session
end

local function moveTo(player: Player, position: Vector3)
	local character = player.Character
	assert(character, "expected a character")
	character:PivotTo(CFrame.new(position))
end

-- Sends an action the way a client would, each with its own operation id.
local function act(session: Session, name: string, args: Context.ActionArgs): Context.ActionResult
	operations += 1
	return NetRouter.dispatch(session, name, args, `op-{operations}`)
end

-- Lets the time of one check pass and runs the frame that makes it.
local function check()
	clock:advance(CHECK_SECONDS)
	frame:Fire(1 / 60)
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
	Beasts = require(ServerScriptService.Server.Services.Beasts)
	NetRouter = require(ServerScriptService.Server.Services.NetRouter)
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	Trip = require(ServerScriptService.Server.Services.Trip)
	players = FakePlayers.new()
	store = FakeProfileStore.new(ProfileRules.template())
	clock = FakeClock.new(1000)
	frame = Signal.new()
	loaded, delivered = {}, {}
	boot()
	Trip.BeastLoaded:Connect(function(_session: Session, beastId: string)
		table.insert(loaded, beastId)
	end)
	Trip.BeastDelivered:Connect(function(_session: Session, beastId: string)
		table.insert(delivered, beastId)
	end)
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

	it("CaptureStart from 9 studs is refused with too_far, using the server position", function()
		local beastId = Beasts.spawn(SPECIES, MEADOW)
		local _, session = enter(8000000001, MEADOW + Vector3.new(9, 0, 0))

		local started = act(session, "CaptureStart", { beastId = beastId })

		expect(started).toEqual({ ok = false, code = "too_far" })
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

	it("does not look at the zones more than five times per second", function()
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
