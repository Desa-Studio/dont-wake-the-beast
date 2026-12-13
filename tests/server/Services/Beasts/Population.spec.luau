--!strict
-- Tests for Beasts, population: Meadow fills from the seed at start, each spot refills 45 s after
-- its beast is captured, and the records of beasts that left the world are dropped.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local COMMON = "meadow_common"

local h: ServerHarness.Harness

-- The sleeping beasts of `species`, in the order they were made.
local function sleeping(species: string): { Beast.Record }
	local found = {}
	for _, record in h.ctx.Beasts.all() do
		if record.species == species and record.state == "Sleeping" then
			table.insert(found, record)
		end
	end
	return found
end

-- Whether `position` is on the strip of Meadow.
local function inMeadow(position: Vector3): boolean
	local meadow = WorldLayout.biome("Meadow")
	return position.Z <= -meadow.start
		and position.Z >= -(meadow.start + meadow.length)
		and math.abs(position.X) <= meadow.width / 2
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot({ modules = { "PlayerSession", "Beasts" } })
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Beasts population", function()
	it("puts 5, 3, 2 and 1 sleeping beasts of the four species in Meadow at start", function()
		local counts = {}
		for _, species in { COMMON, "meadow_uncommon", "meadow_rare", "meadow_epic" } do
			table.insert(counts, #sleeping(species))
		end
		expect(counts).toEqual({ 5, 3, 2, 1 })
		for _, record in h.ctx.Beasts.all() do
			expect(inMeadow(record.position)).toBe(true)
		end
	end)

	it("refills a captured beast's spot 45 s after the capture, at another point", function()
		local old = sleeping(COMMON)[1]
		h.ctx.Beasts.apply(old.id, "Captured")
		ServerHarness.run(h, 44.9)
		expect(#sleeping(COMMON)).toBe(4)
		ServerHarness.run(h, 0.2)
		local now = sleeping(COMMON)
		expect(#now).toBe(5)
		expect(flatDistance(now[5].position, old.position) >= 20).toBe(true)
	end)

	it("drops the record of a delivered beast 60 s later", function()
		local id = sleeping(COMMON)[1].id
		h.ctx.Beasts.apply(id, "Captured")
		h.ctx.Beasts.apply(id, "Delivered")
		ServerHarness.run(h, 59.9)
		expect(h.ctx.Beasts.get(id)).never.toBeNil()
		ServerHarness.run(h, 0.2)
		expect(h.ctx.Beasts.get(id)).toBeNil()
	end)
end)
