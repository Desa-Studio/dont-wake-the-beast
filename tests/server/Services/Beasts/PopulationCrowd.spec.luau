--!strict
-- Tests for Beasts, population, with several players (spec 008, T7): the beasts of the first biome come back
-- sooner the more players there are, so that each has as many new ones as who plays alone, and there never
-- are more of them. Those of the other biomes take what they always took.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FIRST_ID = 8000000001
-- A check of Beasts and a little more.
local CHECK_SECONDS = 0.3

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- `count` players enter.
local function join(count: number)
	for index = 1, count do
		ServerHarness.enter(h, FIRST_ID + index - 1, Vector3.new(0, 3, -30))
	end
end

-- The ids of the sleeping beasts of `species`.
local function sleeping(species: string): { string }
	local ids = {}
	for _, beast in h.ctx.Beasts.all() do
		if beast.species == species and beast.state == "Sleeping" then
			table.insert(ids, beast.id)
		end
	end
	return ids
end

-- How long after its capture a beast of `species` is back, to the second.
local function secondsToComeBack(species: string): number
	local ids = sleeping(species)
	h.ctx.Beasts.apply(ids[1], "Captured")
	for second = 1, Config.RespawnSeconds + 2 do
		ServerHarness.run(h, 1)
		if #sleeping(species) == #ids then
			return second
		end
	end
	return math.huge
end

describe("The beasts of the first biome", function()
	it("take the same as always for one player", function()
		join(1)
		h.ctx.Beasts.apply(sleeping("meadow_rare")[1], "Captured")

		ServerHarness.run(h, Config.RespawnSeconds - CHECK_SECONDS)
		expect(#sleeping("meadow_rare")).toBe(1)
		ServerHarness.run(h, 2 * CHECK_SECONDS)
		expect(#sleeping("meadow_rare")).toBe(2)
	end)

	it("come back eight times as soon with eight, and are no more than before", function()
		join(8)

		expect(secondsToComeBack("meadow_rare")).toBe(math.ceil(Config.RespawnSeconds / 8))
		ServerHarness.run(h, Config.RespawnSeconds)
		expect(#sleeping("meadow_rare")).toBe(2)
	end)

	it("count who is there when the beast is taken", function()
		join(8)
		h.ctx.Beasts.apply(sleeping("meadow_common")[1], "Captured")
		for _, player in h.players:GetPlayers() do
			if player.UserId > FIRST_ID then
				h.players:leave(player)
			end
		end

		ServerHarness.run(h, Config.RespawnSeconds / 8 + CHECK_SECONDS)
		expect(#sleeping("meadow_common")).toBe(5)
	end)
end)

describe("The beasts of the other biomes", function()
	it("take the same with eight players", function()
		join(8)

		local seconds = secondsToComeBack("swamp_rare")

		expect(seconds >= Config.RespawnSeconds and seconds < math.huge).toBe(true)
	end)
end)
