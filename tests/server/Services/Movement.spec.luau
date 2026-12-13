--!strict
-- Tests for Movement: where a player is and how fast that player may walk, from the rules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)
local FakeTrip = require(ReplicatedStorage.Tests.fakes.FakeTrip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 8000000001
local START = Vector3.new(0, 3, -200)
-- A step a little longer than CheckSeconds, so that it always runs one check.
local CYCLE_SECONDS = Config.CheckSeconds * 1.25
-- The weight of the beast that takes 35 % off a new player (Config/Movement.CarryBase is 100).
local HEAVY = 35

local h: ServerHarness.Harness
local trip: FakeTrip.FakeTrip
local Movement: Context.MovementService
local PlayerSession: Context.PlayerSessionService
local players: FakePlayers.FakePlayers

local function sessionOf(player: Player): Session
	local session = PlayerSession.get(player)
	assert(session, "expected an open session for the player")
	return session
end

local function walkSpeedOf(character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	assert(humanoid, "expected the character to have a Humanoid")
	return humanoid.WalkSpeed
end

-- The walk speed of the character `player` has now.
local function speedOf(player: Player): number
	return walkSpeedOf(assert(player.Character, "expected a character"))
end

-- A player in the game, standing in Meadow, who carries `weight` (nothing when nil).
local function enter(weight: number?, restless: boolean?): (Player, Session)
	local player, session = ServerHarness.enter(h, USER_ID, START)
	if weight then
		trip.setLoad(session, { weight = weight, restless = restless == true })
	end
	return player, session
end

-- Runs one check of Movement.
local function cycle()
	ServerHarness.step(h, CYCLE_SECONDS)
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	trip = FakeTrip.new()
	h = ServerHarness.boot({
		modules = { "PlayerSession", "NetRouter", "Persistence", "Movement", trip },
	})
	Movement, PlayerSession, players = h.ctx.Movement, h.ctx.PlayerSession, h.players
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Movement.setWalkFactor", function()
	it("setWalkFactor multiplies BaseWalkSpeed", function()
		local player = players:join(USER_ID)
		local character = players:spawn(player)

		Movement.setWalkFactor(sessionOf(player), 2)

		expect(walkSpeedOf(character)).toBe(32)
	end)

	it("throws on a factor below 0.35 or above 3", function()
		local player = players:join(USER_ID)
		local character = players:spawn(player)
		local session = sessionOf(player)

		expect(function()
			Movement.setWalkFactor(session, 0.34)
		end).toThrow("walk factor")
		expect(function()
			Movement.setWalkFactor(session, 3.01)
		end).toThrow("walk factor")
		expect(function()
			Movement.setWalkFactor(session, 0 / 0)
		end).toThrow("walk factor")
		expect(walkSpeedOf(character)).toBe(16)
	end)

	it("accepts the two ends of the range", function()
		local player = players:join(USER_ID)
		local character = players:spawn(player)
		local session = sessionOf(player)

		Movement.setWalkFactor(session, 0.35)
		expect(walkSpeedOf(character)).toBeCloseTo(5.6, 5)
		Movement.setWalkFactor(session, 3)
		expect(walkSpeedOf(character)).toBe(48)
	end)
end)

describe("Movement across characters", function()
	it("gives a new character the base speed, whatever the place sets by default", function()
		players.characterWalkSpeed = 24
		local player = players:join(USER_ID)
		local character = players:spawn(player)

		expect(walkSpeedOf(character)).toBe(16)
	end)

	it("keeps the factor when the character respawns", function()
		local player = players:join(USER_ID)
		players:spawn(player)
		Movement.setWalkFactor(sessionOf(player), 1.4)

		local respawned = players:spawn(player)

		expect(walkSpeedOf(respawned)).toBeCloseTo(22.4, 5)
	end)

	it("remembers a factor set before the first character exists", function()
		local player = players:join(USER_ID)
		Movement.setWalkFactor(sessionOf(player), 2)

		expect(walkSpeedOf(players:spawn(player))).toBe(32)
	end)

	it("applies the speed to a Humanoid that arrives late", function()
		local player = players:join(USER_ID)
		h.store:answer()
		trip.setLoad(sessionOf(player), { weight = HEAVY, restless = false })
		local character = players:spawn(player, START, false)
		cycle()

		Instance.new("Humanoid").Parent = character
		task.wait()

		expect(walkSpeedOf(character)).toBeCloseTo(10.4, 5)
	end)
end)

describe("Movement speed from the rules", function()
	it("a player carrying nothing walks at the base speed of the fixed Speed", function()
		local player, session = enter()
		Movement.setWalkFactor(session, 2)

		cycle()

		expect(speedOf(player)).toBe(16)
	end)

	it("carrying weight 35 walks at 0.65 of the base", function()
		local player = enter(HEAVY)

		cycle()

		expect(speedOf(player)).toBeCloseTo(10.4, 5)
	end)

	it("SprintSet makes the player 1.4 times faster on the server", function()
		local player, session = enter()

		expect(ServerHarness.act(h, session, "SprintSet", { on = true }).ok).toBe(true)
		cycle()

		expect(speedOf(player)).toBeCloseTo(22.4, 5)
	end)

	it("a restless beast takes 15 % more off", function()
		local player = enter(HEAVY, true)

		cycle()

		expect(speedOf(player)).toBeCloseTo(8.84, 5)
	end)
end)

describe("Movement writes of the walk speed", function()
	it("does not write the walk speed again while nothing changes", function()
		local player = enter(HEAVY)
		local character = assert(player.Character, "expected a character")
		local humanoid = assert(character:FindFirstChildOfClass("Humanoid"), "expected a Humanoid")
		local writes = 0
		humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
			writes += 1
		end)

		for _ = 1, 5 do
			cycle()
			task.wait()
		end

		expect(writes).toBe(1)
	end)
end)

describe("Movement and the other modules", function()
	it("keeps a factor that a module set from a listener that ran before its own", function()
		-- The Signal library runs the newest connection first, so a module that starts after
		-- Movement hears of a session before Movement does.
		PlayerSession.SessionAdded:Connect(function(session: Session)
			Movement.setWalkFactor(session, 2)
		end)

		local player = players:join(USER_ID)

		expect(walkSpeedOf(players:spawn(player))).toBe(32)
	end)

	it("ignores a factor for a session that already closed", function()
		local player = players:join(USER_ID)
		local character = players:spawn(player)
		local session = sessionOf(player)
		players:leave(player)

		Movement.setWalkFactor(session, 2)

		expect(walkSpeedOf(character)).toBe(16)
	end)
end)

describe("Movement.positionOf", function()
	it("positionOf is nil for a player without a character", function()
		local player = players:join(USER_ID)

		expect(Movement.positionOf(sessionOf(player))).toBeNil()
	end)

	it("is where the root part of the character is", function()
		local player = players:join(USER_ID)
		players:spawn(player, Vector3.new(10, 3, -20))

		expect(Movement.positionOf(sessionOf(player))).toEqual(Vector3.new(10, 3, -20))
	end)
end)

describe("Movement.setSprint", function()
	it(
		"isSprinting is false until setSprint turns it on, and forgotten when the session closes",
		function()
			local player = players:join(USER_ID)
			local session = sessionOf(player)
			expect(Movement.isSprinting(session)).toBe(false)

			Movement.setSprint(session, true)
			expect(Movement.isSprinting(session)).toBe(true)
			Movement.setSprint(session, false)
			expect(Movement.isSprinting(session)).toBe(false)

			Movement.setSprint(session, true)
			players:leave(player)
			expect(Movement.isSprinting(session)).toBe(false)
		end
	)
end)

describe("Movement.teleport", function()
	it("puts the character where it is told", function()
		local player = players:join(USER_ID)
		players:spawn(player, Vector3.new(10, 3, -20))

		Movement.teleport(sessionOf(player), CFrame.new(40, 3, 60))

		expect(Movement.positionOf(sessionOf(player))).toEqual(Vector3.new(40, 3, 60))
	end)
end)
