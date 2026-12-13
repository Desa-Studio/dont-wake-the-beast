--!strict
-- Tests for World.isOnCollectPlate: where a player collects the coins of their pen (decision D62).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local h: ServerHarness.Harness?

-- A position on the ground at `point`, at the height of a character.
local function at(point: WorldLayout.Point): Vector3
	return Vector3.new(point.x, 3, point.z)
end

afterEach(function()
	if h then
		ServerHarness.destroy(h)
		h = nil
	end
end)

describe("World.isOnCollectPlate", function()
	it(
		"isOnCollectPlate is true on the own plate and false on another player's or beside it",
		function()
			jest.resetModules()
			local harness =
				ServerHarness.boot({ modules = { "PlayerSession", "PlayerStateSync", "World" } })
			h = harness
			local World: Context.WorldService = harness.ctx.World
			local owner = assert(harness.ctx.PlayerSession.get(harness.players:join(8000000001)))
			local neighbour =
				assert(harness.ctx.PlayerSession.get(harness.players:join(8000000002)))
			local mine, theirs = WorldLayout.plot(1).plate, WorldLayout.plot(2).plate

			expect(World.isOnCollectPlate(owner, at(mine.center))).toBe(true)
			expect(World.isOnCollectPlate(owner, at(theirs.center))).toBe(false)
			expect(World.isOnCollectPlate(neighbour, at(mine.center))).toBe(false)
			local beside = { x = mine.center.x + mine.size.x, z = mine.center.z }
			expect(World.isOnCollectPlate(owner, at(beside))).toBe(false)
		end
	)
end)
