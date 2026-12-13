--!strict
-- Tests for World/Characters: where each character goes, the collision group that keeps players
-- from bumping into each other, and the plot number each client gets.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local GROUP = "Characters"
local FIRST_USER = 8000000001

local h: ServerHarness.Harness

local function expectOnSpawn(character: Model, index: number)
	local spawn = WorldLayout.plot(index).spawn
	local position = character:GetPivot().Position
	expect(position.X).toBeCloseTo(spawn.x, 3)
	expect(position.Z).toBeCloseTo(spawn.z, 3)
end

-- Fills every plot, one player each, from FIRST_USER on.
local function fillRow(): { Player }
	local players = {}
	for index = 1, Config.PlotCount do
		table.insert(players, h.players:join(FIRST_USER + index - 1))
	end
	return players
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("World/Characters", function()
	it(
		"puts every part of a character in the Characters group, which does not collide with itself",
		function()
			local player = h.players:join(FIRST_USER)
			local character = h.players:spawn(player)
			local late = Instance.new("Part")
			late.Parent = character
			task.wait()

			for _, item in character:GetDescendants() do
				if item:IsA("BasePart") then
					expect(item.CollisionGroup).toBe(GROUP)
				end
			end
			expect(PhysicsService:CollisionGroupsAreCollidable(GROUP, GROUP)).toBe(false)
		end
	)

	it("places the next character of a player on their plot after a respawn", function()
		h.players:join(FIRST_USER)
		local player = h.players:join(FIRST_USER + 1)
		h.players:spawn(player):PivotTo(CFrame.new(0, 3, -200))

		local next = h.players:spawn(player)

		expectOnSpawn(next, 2)
	end)

	it("places a character that already existed when the plot was assigned", function()
		local first = fillRow()[1]
		local waiting = h.players:join(FIRST_USER + 100)
		local character = h.players:spawn(waiting)
		h.players:leave(first)

		expect(h.ctx.World.plotOf(assert(h.ctx.PlayerSession.get(waiting), "expected a session"))).toBe(
			1
		)
		expectOnSpawn(character, 1)
	end)

	it("publishes the plot number to the player's client", function()
		h.players:join(FIRST_USER)
		local player = ServerHarness.enter(h, FIRST_USER + 1, Vector3.new(0, 3, -30))

		ServerHarness.step(h, 1)

		expect(ServerHarness.lastState(h, player, "plot")).toBe(2)
	end)
end)

describe("World/Characters with Movement", function()
	it("puts a waiting character on its new plot through Movement.teleport (D57)", function()
		local first = fillRow()[1]
		local waiting = h.players:join(FIRST_USER + 100)
		local character = h.players:spawn(waiting)
		local session = assert(h.ctx.PlayerSession.get(waiting), "expected a session")
		local teleport = jest.spyOn(h.ctx.Movement, "teleport")
		h.players:leave(first)

		expect(h.ctx.World.plotOf(session)).toBe(1)

		-- The watch takes the spawn as the last valid place: a waiting player may carry a beast.
		expect(teleport).toHaveBeenCalledTimes(1)
		expect(teleport.mock.calls[1][1]).toBe(session)
		expectOnSpawn(character, 1)
	end)

	it(
		"puts a respawned character on its plot with PivotTo: the watch forgot the last one",
		function()
			local player = h.players:join(FIRST_USER)
			h.players:spawn(player)
			local teleport = jest.spyOn(h.ctx.Movement, "teleport")

			local next = h.players:spawn(player)

			expect(teleport).never.toHaveBeenCalled()
			expectOnSpawn(next, 1)
		end
	)
end)
