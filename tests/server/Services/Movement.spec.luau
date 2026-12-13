--!strict
-- Tests for Movement: where a player is and how fast that player may walk.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local FakePlayers = require(ReplicatedStorage.Tests.fakes.FakePlayers)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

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

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	PlayerSession = require(ServerScriptService.Server.Services.PlayerSession)
	Movement = require(ServerScriptService.Server.Services.Movement)
	players = FakePlayers.new()
	Lifecycle.run({ PlayerSession, Movement }, { players = players:asService() })
end)

describe("Movement.setWalkFactor", function()
	it("setWalkFactor multiplies BaseWalkSpeed", function()
		local player = players:join(8000000001)
		local character = players:spawn(player)

		Movement.setWalkFactor(sessionOf(player), 2)

		expect(walkSpeedOf(character)).toBe(32)
	end)

	it("throws on a factor below 0.35 or above 3", function()
		local player = players:join(8000000001)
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
		local player = players:join(8000000001)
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
		local player = players:join(8000000001)
		local character = players:spawn(player)

		expect(walkSpeedOf(character)).toBe(16)
	end)

	it("keeps the factor when the character respawns", function()
		local player = players:join(8000000001)
		players:spawn(player)
		Movement.setWalkFactor(sessionOf(player), 1.4)

		local respawned = players:spawn(player)

		expect(walkSpeedOf(respawned)).toBeCloseTo(22.4, 5)
	end)

	it("remembers a factor set before the first character exists", function()
		local player = players:join(8000000001)
		Movement.setWalkFactor(sessionOf(player), 2)

		expect(walkSpeedOf(players:spawn(player))).toBe(32)
	end)
end)

describe("Movement and the other modules", function()
	it("keeps a factor that a module set from a listener that ran before its own", function()
		-- The Signal library runs the newest connection first, so a module that starts after
		-- Movement hears of a session before Movement does.
		PlayerSession.SessionAdded:Connect(function(session: Session)
			Movement.setWalkFactor(session, 2)
		end)

		local player = players:join(8000000001)

		expect(walkSpeedOf(players:spawn(player))).toBe(32)
	end)

	it("ignores a factor for a session that already closed", function()
		local player = players:join(8000000001)
		local character = players:spawn(player)
		local session = sessionOf(player)
		players:leave(player)

		Movement.setWalkFactor(session, 2)

		expect(walkSpeedOf(character)).toBe(16)
	end)
end)

describe("Movement.positionOf", function()
	it("positionOf is nil for a player without a character", function()
		local player = players:join(8000000001)

		expect(Movement.positionOf(sessionOf(player))).toBeNil()
	end)

	it("is where the root part of the character is", function()
		local player = players:join(8000000001)
		players:spawn(player, Vector3.new(10, 3, -20))

		expect(Movement.positionOf(sessionOf(player))).toEqual(Vector3.new(10, 3, -20))
	end)
end)

describe("Movement.setSprint", function()
	it(
		"isSprinting is false until setSprint turns it on, and forgotten when the session closes",
		function()
			local player = players:join(8000000001)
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
		local player = players:join(8000000001)
		players:spawn(player, Vector3.new(10, 3, -20))

		Movement.teleport(sessionOf(player), CFrame.new(40, 3, 60))

		expect(Movement.positionOf(sessionOf(player))).toEqual(Vector3.new(40, 3, 60))
	end)
end)
