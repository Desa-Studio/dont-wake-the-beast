--!strict
-- Tests for DecorRules: what may stand where beasts sleep, and where the decoration of a biome goes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BlockKit = require(ReplicatedStorage.Shared.Config.BlockKit)
local DecorRules = require(ReplicatedStorage.Shared.Rules.DecorRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local Decor = require(ReplicatedStorage.Shared.Types.Decor)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local GREEN = Color3.new(0, 1, 0)

-- A block of `size` with its middle `y` studs over the ground.
local function blockAt(size: Vector3, y: number)
	return BlockKit.block("Block", size, Vector3.new(0, y, 0), GREEN)
end

describe("DecorRules.hides", function()
	it("lets what is low, thin or overhead stand where beasts sleep", function()
		expect(DecorRules.hides(blockAt(Vector3.new(3, 1, 3), 0.5), 1)).toBe(false)
		expect(DecorRules.hides(blockAt(Vector3.new(1, 9, 1), 4.5), 1)).toBe(false)
		expect(DecorRules.hides(blockAt(Vector3.new(8, 4, 8), 10), 1)).toBe(false)
	end)

	it("finds what would cover a beast, at the size it is drawn", function()
		expect(DecorRules.hides(blockAt(Vector3.new(4, 4, 4), 2), 1)).toBe(true)
		expect(DecorRules.hides(blockAt(Vector3.new(1, 9, 1), 4.5), 2)).toBe(true)
		expect(DecorRules.hides(blockAt(Vector3.new(3, 1, 3), 0.5), 2)).toBe(true)
	end)

	it("measures a block as it is turned", function()
		local slab = blockAt(Vector3.new(6, 0.5, 6), 1)
		expect(DecorRules.hides(slab, 1)).toBe(false)
		expect(DecorRules.hides(BlockKit.turned(slab, 80, 0, 0), 1)).toBe(true)
	end)
end)

describe("DecorRules zones", function()
	it("covers the whole strip of a biome", function()
		local strip, field = WorldLayout.biome("Swamp"), DecorRules.field("Swamp")
		expect(field.size).toEqual({ x = strip.width, z = strip.length })
		expect(field.center.z + field.size.z / 2).toBe(-strip.start)
	end)

	it("stands the border outside the walls", function()
		local wall = WorldLayout.biome("Swamp").width / 2
		for _, zone in DecorRules.sides("Swamp", 5, 40) do
			expect(math.abs(zone.center.x) - zone.size.x / 2).toBe(wall + 5)
			expect(math.abs(zone.center.x) + zone.size.x / 2).toBe(wall + 40)
		end
	end)

	it("closes the two ends of the map and no other", function()
		local bounds = WorldLayout.bounds()
		local near = assert(DecorRules.ending("Meadow", 0, 10, 0), "expected the near end")
		local far = assert(DecorRules.ending("Canyon", 0, 10, 0), "expected the far end")
		expect(near.center.z - 5).toBe(bounds.center.z + bounds.size.z / 2)
		expect(far.center.z + 5).toBe(bounds.center.z - bounds.size.z / 2)
		expect(DecorRules.ending("Swamp", 0, 10, 0)).toBeNil()
	end)
end)

-- Whether `a` and `b` share any ground.
local function overlaps(a: WorldLayout.Zone, b: WorldLayout.Zone): boolean
	return math.abs(a.center.x - b.center.x) < (a.size.x + b.size.x) / 2 - 1e-9
		and math.abs(a.center.z - b.center.z) < (a.size.z + b.size.z) / 2 - 1e-9
end

describe("DecorRules round the plaza", function()
	it("keeps what stands far from the walls as far from the shoulders of the plaza", function()
		for _, zone in DecorRules.sides("Meadow", 84, 100) do
			local isOfStage = zone.center.z < -60
			if isOfStage then
				expect(zone.center.z + zone.size.z / 2).toBe(-60 - 84)
			end
		end
		for _, zone in DecorRules.sides("Swamp", 84, 100) do
			expect(zone.center.z + zone.size.z / 2).toBe(-460)
		end
	end)

	it("covers the shoulders of the plaza, in the first biome only", function()
		expect(DecorRules.shoulders("Meadow", 0, 2)).toEqual({
			{ center = { x = -144, z = -61 }, size = { x = 84, z = 2 } },
			{ center = { x = 144, z = -61 }, size = { x = 84, z = 2 } },
		})
		expect(DecorRules.shoulders("Swamp", 0, 2)).toEqual({})
	end)

	it("closes each end as wide as the map is there", function()
		expect(assert(DecorRules.ending("Meadow", 0, 10, 0), "near end").size.x).toBe(368)
		expect(assert(DecorRules.ending("Canyon", 0, 10, 0), "far end").size.x).toBe(200)
	end)

	it("puts nothing on the ground a player walks on", function()
		for _, name in WorldLayout.biomes() do
			for _, reach in { { 0, 2 }, { 5, 40 }, { 0, 110 } } do
				local zones = DecorRules.sides(name, reach[1], reach[2])
				local ending = DecorRules.ending(name, reach[1], reach[2], reach[2])
				if ending then
					table.insert(zones, ending)
				end
				for _, zone in DecorRules.shoulders(name, reach[1], reach[2]) do
					table.insert(zones, zone)
				end
				for _, zone in zones do
					local onMap = overlaps(zone, WorldLayout.base())
						or overlaps(zone, WorldLayout.stages())
					expect({ name, zone, onMap }).toEqual({ name, zone, false })
				end
			end
		end
	end)
end)

describe("DecorRules.spots", function()
	local AREA: WorldLayout.Zone = { center = { x = 10, z = -50 }, size = { x = 60, z = 100 } }
	local TAKEN: { WorldLayout.Zone } = {
		{ center = { x = 10, z = -50 }, size = { x = 60, z = 30 } },
	}
	local PREFAB: Decor.Prefab = { Room = 3, Blocks = {} }
	local SCATTER: Decor.Scatter = {
		Prefabs = { PREFAB },
		Count = 10,
		Clump = 3,
		Spread = 6,
		Scale = { 1, 2 },
		Turn = 30,
	}

	it("keeps each thing inside its area with its room clear of what is taken", function()
		local spots = DecorRules.spots(Random.new(5), SCATTER, AREA, TAKEN)
		expect(#spots > 15).toBe(true)
		for _, spot in spots do
			local point = { x = spot.x, z = spot.z }
			local room = PREFAB.Room * spot.scale
			expect(WorldLayout.inRectangle(point, AREA.center, AREA.size)).toBe(true)
			expect(ZoneRules.isClear(point, ZoneRules.grown(TAKEN, room))).toBe(true)
			expect(spot.scale >= 1 and spot.scale <= 2 and math.abs(spot.yaw) <= 30).toBe(true)
		end
	end)

	it("gives the same places for the same seed", function()
		local first = DecorRules.spots(Random.new(5), SCATTER, AREA, TAKEN)
		expect(DecorRules.spots(Random.new(5), SCATTER, AREA, TAKEN)).toEqual(first)
		expect(DecorRules.spots(Random.new(6), SCATTER, AREA, TAKEN)).never.toEqual(first)
	end)

	it("leaves out what finds no clear place", function()
		expect(DecorRules.spots(Random.new(5), SCATTER, AREA, { AREA })).toEqual({})
	end)
end)

describe("DecorRules.along", function()
	it("sets pieces end to end over the whole length of a line", function()
		local line: WorldLayout.Zone = { center = { x = 5, z = -50 }, size = { x = 2, z = 100 } }
		local points, spacing = DecorRules.along(line, 30)
		expect(#points).toBe(4)
		expect(spacing).toBe(25)
		expect(points[1].z - spacing / 2).toBeCloseTo(-100, 4)
		expect(points[4].z + spacing / 2).toBeCloseTo(0, 4)
		for _, point in points do
			expect(point.x).toBe(5)
		end
	end)

	it("follows the longer side", function()
		local points = DecorRules.along({ center = { x = 0, z = 9 }, size = { x = 60, z = 2 } }, 30)
		expect(points).toEqual({ { x = -15, z = 9 }, { x = 15, z = 9 } })
	end)
end)

describe("DecorRules.footprint", function()
	it("reaches as far over the ground as the farthest block, whatever its height", function()
		local near = blockAt(Vector3.new(2, 9, 2), 4.5)
		local far = BlockKit.block("Tail", Vector3.new(1, 1, 4), Vector3.new(0, 1, 5), GREEN)
		expect(DecorRules.footprint({ near, far })).toBeCloseTo(7, 4)
		expect(DecorRules.footprint({ near })).toBeCloseTo(1, 4)
	end)
end)
