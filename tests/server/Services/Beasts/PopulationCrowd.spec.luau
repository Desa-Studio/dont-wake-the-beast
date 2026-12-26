--!strict
-- Tests for Beasts, population, with several players (N-D01 of spec 009): the beasts of the first biome come
-- back sooner the more players hunt there, so that each has as many new ones as who plays alone, and there
-- never are more of them. Who does nothing does not count, and the other biomes take what they always took.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Config = require(ReplicatedStorage.Shared.Config.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local FIRST_ID = 8000000001
local HOME = Vector3.new(0, 3, -30)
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
		ServerHarness.enter(h, FIRST_ID + index - 1, HOME)
	end
end

-- The ids of the beasts of `species` that sleep for anybody.
local function sleeping(species: string): { string }
	local ids = {}
	for _, beast in h.ctx.Beasts.all() do
		local isFree = beast.state == "Sleeping" and beast.laidFor == nil
		if beast.species == species and isFree then
			table.insert(ids, beast.id)
		end
	end
	return ids
end

-- The player `index` takes the first sleeping beast of `species`, as Trip does.
local function take(index: number, species: string)
	local id = sleeping(species)[1]
	assert(h.ctx.Beasts.apply(id, "Captured"), "expected a sleeping beast")
	h.ctx.Beasts.setCarrier(id, FIRST_ID + index - 1)
end

-- How long after the player `index` takes a beast of `species` there are as many as before, to the
-- second.
local function secondsToComeBack(index: number, species: string): number
	local before = #sleeping(species)
	take(index, species)
	for second = 1, Config.RespawnSeconds + 2 do
		ServerHarness.run(h, 1)
		if #sleeping(species) >= before then
			return second
		end
	end
	return math.huge
end

describe("The beasts of the first biome", function()
	it("take the same as always for one player", function()
		join(1)
		take(1, "meadow_rare")

		ServerHarness.run(h, Config.RespawnSeconds - CHECK_SECONDS)
		expect(#sleeping("meadow_rare")).toBe(1)
		ServerHarness.run(h, 2 * CHECK_SECONDS)
		expect(#sleeping("meadow_rare")).toBe(2)
	end)

	it("take the same for one who hunts among seven who do nothing", function()
		join(8)
		take(1, "meadow_common")
		ServerHarness.run(h, 1)

		expect(secondsToComeBack(1, "meadow_rare") >= Config.RespawnSeconds).toBe(true)
	end)

	it("come back three times as soon with three who hunt, and are no more than before", function()
		join(8)
		take(1, "meadow_common")
		take(2, "meadow_common")

		expect(secondsToComeBack(3, "meadow_rare")).toBe(math.ceil(Config.RespawnSeconds / 3))
		ServerHarness.run(h, Config.RespawnSeconds)
		expect(#sleeping("meadow_rare")).toBe(2)
	end)
end)

describe("Who shares the wait of the first biome", function()
	it("forget who has not hunted there for a while, and who left", function()
		join(3)
		take(1, "meadow_common")
		-- Past the night too, the longest one: at dawn every spot refills at once.
		ServerHarness.run(h, Config.HunterSeconds + Config.RespawnSeconds + Night.LongSeconds)
		take(2, "meadow_common")
		h.players:leave(h.players:GetPlayers()[2])
		ServerHarness.enter(h, FIRST_ID + 1, HOME)

		expect(secondsToComeBack(3, "meadow_rare") >= Config.RespawnSeconds).toBe(true)
	end)

	it("count who takes one that came from no spot, as the first of a new player", function()
		join(2)
		local own = h.ctx.Beasts.spawn("meadow_common", Vector3.new(0, 1, -100))
		h.ctx.Beasts.apply(own, "Captured")
		h.ctx.Beasts.setCarrier(own, FIRST_ID)

		expect(secondsToComeBack(2, "meadow_rare")).toBe(math.ceil(Config.RespawnSeconds / 2))
	end)

	it("do not count who hunts in another biome", function()
		join(2)
		take(2, "swamp_common")

		expect(secondsToComeBack(1, "meadow_rare") >= Config.RespawnSeconds).toBe(true)
	end)
end)

describe("The beasts of the other biomes", function()
	it("take the same with several players", function()
		join(3)
		take(1, "swamp_common")
		take(2, "swamp_common")

		local seconds = secondsToComeBack(3, "swamp_rare")

		expect(seconds >= Config.RespawnSeconds and seconds < math.huge).toBe(true)
	end)
end)
