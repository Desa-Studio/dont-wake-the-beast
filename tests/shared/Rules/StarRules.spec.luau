--!strict
-- Tests for StarRules: when a star falls, on which beast and what it turns it into (spec 007, J4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local StarRules = require(ReplicatedStorage.Shared.Rules.StarRules)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local STAR = Wonders.Star

-- A normal beast asleep at `x`, `z`, with what `changes` says.
local function beast(id: string, x: number, z: number, species: string?): Beast.Record
	return {
		id = id,
		species = species or "swamp_common",
		mutation = nil,
		size = nil,
		state = "Sleeping",
		position = Vector3.new(x, 1, z),
	}
end

local function nobody(): boolean
	return false
end

describe("StarRules.nextFall", function()
	it("falls every EverySeconds of the clock all servers share", function()
		local first = StarRules.nextFall(0)
		expect(StarRules.nextFall(first)).toBe(first + STAR.EverySeconds)
		expect(StarRules.nextFall(first + 1)).toBe(first + STAR.EverySeconds)
		-- Two servers that started at other times agree.
		local late = 1766600000
		expect((StarRules.nextFall(late) - first) % STAR.EverySeconds).toBe(0)
	end)

	it("is told at a dawn, WarnSeconds before", function()
		local called = StarRules.nextFall(5000) - STAR.WarnSeconds
		expect(called % STAR.EverySeconds).toBe(STAR.DawnSeconds)
	end)
end)

describe("StarRules.mutationFor", function()
	it("gives Golden 75 %, Crystal 22 % and Shadow 3 %", function()
		local counts: { [string]: number } = { Golden = 0, Crystal = 0, Shadow = 0 }
		for step = 0, 999 do
			counts[StarRules.mutationFor((step + 0.5) / 1000)] += 1
		end
		expect(counts).toEqual({ Golden = 750, Crystal = 220, Shadow = 30 })
	end)

	it("always gives one", function()
		expect(StarRules.mutationFor(0)).toBeDefined()
		expect(StarRules.mutationFor(1)).toBeDefined()
	end)
end)

describe("StarRules.canFall", function()
	it("falls on a normal beast asleep and on no other", function()
		expect(StarRules.canFall(beast("a", 0, 0), nobody)).toBe(true)

		local mutated = beast("b", 0, 0)
		mutated.mutation = "Golden"
		local carried = beast("c", 0, 0)
		carried.state = "Carried"
		local loose = beast("d", 0, 0)
		loose.state = "Loose"
		local legendary = beast("e", 0, 0, "swamp_legendary")
		for _, record in { mutated, carried, loose, legendary } do
			expect(StarRules.canFall(record, nobody)).toBe(false)
		end
	end)

	it("never falls on one somebody is capturing", function()
		local held = beast("held", 0, 0)
		expect(StarRules.canFall(held, function(id: string): boolean
			return id == "held"
		end)).toBe(false)
	end)
end)

describe("StarRules.nearest", function()
	it("turns to the nearest one of the same biome", function()
		local records = {
			beast("far", 90, 0),
			beast("near", 30, 0),
			beast("other", 1, 0, "canyon_common"),
		}
		local found = StarRules.nearest(records, "Swamp", { x = 0, z = 0 }, nobody)
		expect(found and found.id).toBe("near")
	end)

	it("finds none in a biome without any", function()
		local records = { beast("a", 0, 0) }
		expect(StarRules.nearest(records, "Frost", { x = 0, z = 0 }, nobody)).toBeNil()
	end)
end)

describe("StarRules.pick", function()
	local records = {
		beast("meadow", 0, 0, "meadow_common"),
		beast("swamp", 0, 0),
		beast("legendary", 0, 0, "frost_legendary"),
	}

	-- How many of 100 even rolls give each beast.
	local function countsOf(open: { { string } }): { [string]: number }
		local counts: { [string]: number } = {}
		for step = 0, 99 do
			local found = StarRules.pick(records, open, (step + 0.5) / 100, 0.5, nobody)
			local id = if found then found.id else "none"
			counts[id] = (counts[id] or 0) + 1
		end
		return counts
	end

	it("goes where most players can go", function()
		local all = { { "Meadow" }, { "Meadow" }, { "Meadow" }, { "Meadow", "Swamp" } }
		local counts = countsOf(all)
		expect(counts.swamp > 0).toBe(true)
		expect(counts.meadow > 4 * counts.swamp).toBe(true)
	end)

	it("skips the biomes without a beast it can fall on", function()
		expect(countsOf({ { "Frost", "Swamp" } })).toEqual({ swamp = 100 })
		expect(countsOf({ { "Frost" } })).toEqual({ none = 100 })
		expect(countsOf({})).toEqual({ none = 100 })
	end)
end)
