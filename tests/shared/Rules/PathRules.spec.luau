--!strict
-- Tests for PathRules: a way on the ground that goes round what is solid, and that from every plot it
-- takes a new player to the beasts of the tutorial and back (spec 005, C06).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Tutorial = require(ReplicatedStorage.Shared.Config.Tutorial)
local World = require(ReplicatedStorage.Shared.Config.World)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Point = WorldLayout.Point
type Zone = WorldLayout.Zone

local SEEDS = 20
local ROOM = 2
-- What a way may be short of its room, for the precision of its numbers.
local SLACK = 0.05

local function zone(x: number, z: number, width: number, depth: number): Zone
	return { center = { x = x, z = z }, size = { x = width, z = depth } }
end

-- The way from `from` to `to` that keeps `room` studs from `solids`.
local function around(from: Point, to: Point, solids: { Zone }, room: number): { Point }
	return PathRules.around(from, to, PathRules.blocks(solids, room))
end

-- Every zone of `solids`, `room` studs wider, that a step of `way` goes through.
local function crossed(way: { Point }, solids: { Zone }, room: number): { number }
	local wide, met = ZoneRules.grown(solids, room), {}
	for index = 2, #way do
		for _, at in ZoneRules.entered(way[index - 1], way[index], wide) do
			table.insert(met, at)
		end
	end
	return met
end

local function lengthOf(way: { Point }): number
	local length = 0
	for index = 2, #way do
		local from, to = way[index - 1], way[index]
		length += math.sqrt((to.x - from.x) ^ 2 + (to.z - from.z) ^ 2)
	end
	return length
end

describe("PathRules.around", function()
	it("goes straight where nothing is in the way", function()
		local from, to = { x = 0, z = 0 }, { x = 0, z = 50 }
		expect(around(from, to, { zone(20, 25, 10, 10) }, ROOM)).toEqual({ from, to })
	end)

	it("goes round what is in the way by its near side, with room to spare", function()
		local solids = { zone(3, 25, 20, 10) }
		local way = around({ x = 0, z = 0 }, { x = 0, z = 50 }, solids, ROOM)

		expect(way).toEqual({
			{ x = 0, z = 0 },
			{ x = -9, z = 18 },
			{ x = -9, z = 32 },
			{ x = 0, z = 50 },
		})
	end)

	it("does not squeeze between two that leave no room", function()
		local solids = { zone(-6, 25, 10, 4), zone(6, 25, 10, 4) }
		local way = around({ x = 0, z = 0 }, { x = 1, z = 50 }, solids, ROOM)

		expect(crossed(way, solids, ROOM - SLACK)).toEqual({})
		expect(#way).toBe(4)
	end)

	it("comes out of a yard with three walls", function()
		local solids = { zone(0, 20, 22, 2), zone(-10, 10, 2, 20), zone(10, 10, 2, 20) }
		local way = around({ x = 0, z = 10 }, { x = 0, z = 40 }, solids, ROOM)

		expect(crossed(way, solids, ROOM - SLACK)).toEqual({})
		expect(lengthOf(way)).toBeGreaterThan(50)
	end)
end)

describe("PathRules.around at its ends", function()
	it("leaves what the player leans on and gets to what stands by a wall", function()
		-- Both ends are nearer to the wall than the room, on its two sides.
		local solids = { zone(0, 25, 40, 2) }
		local from, to = { x = 15, z = 23.5 }, { x = 15, z = 26.5 }
		local way = around(from, to, solids, ROOM)

		expect(way[1]).toEqual(from)
		expect(way[#way]).toEqual(to)
		expect(crossed(way, solids, 0)).toEqual({})
		expect(way[2]).toEqual({ x = 22, z = 22 })
	end)

	it("does not go round what an end is in", function()
		local solids = { zone(0, 0, 10, 10), zone(0, 40, 10, 10) }
		local from, to = { x = 0, z = 0 }, { x = 1, z = 40 }
		expect(around(from, to, solids, ROOM)).toEqual({ from, to })
	end)

	it("goes straight when there is no way", function()
		local solids =
			{ zone(0, 20, 22, 2), zone(0, 0, 22, 2), zone(-10, 10, 2, 22), zone(10, 10, 2, 22) }
		local from, to = { x = 0, z = 10 }, { x = 0, z = 40 }
		expect(around(from, to, solids, ROOM)).toEqual({ from, to })
	end)
end)

describe("PathRules.follow", function()
	local solids = { zone(3, 25, 20, 10) }
	local blocks = PathRules.blocks(solids, ROOM)
	local way = PathRules.around({ x = 0, z = 0 }, { x = 0, z = 50 }, blocks)

	it("goes on from where the player is, past the turns they made", function()
		local here = { x = -9.5, z = 20 }
		expect(PathRules.follow(way, here, blocks)).toEqual({ here, way[3], way[4] })
		local beyond = { x = -9.5, z = 34 }
		expect(PathRules.follow(way, beyond, blocks)).toEqual({ beyond, way[4] })
	end)

	it("gives none to who strayed behind something", function()
		expect(PathRules.follow({ way[1], way[2] }, { x = 16, z = 25 }, blocks)).toBeNil()
	end)
end)

-- What a player walks round on `seed`: the fixed solids and every beast of Meadow but the one at
-- `target`, as the server lays them.
local function solidsOf(spawns: { SpawnRules.Spawn }, target: Point): { Zone }
	local solids = table.clone(PathRules.fixed())
	for _, spawn in spawns do
		if spawn.point ~= target then
			table.insert(solids, { center = spawn.point, size = { x = 3, z = 4 } })
		end
	end
	return solids
end

-- What is wrong with the way from `from` to `to`, "" for nothing. An end inside a solid, as the treadmill, is
-- not walked round, and neither is one it touches: a beast that sleeps against the one they go for, which
-- they capture from farther than that.
local function faultOf(from: Point, to: Point, solids: { Zone }): string
	local way = around(from, to, solids, Tutorial.WayRoom)
	local others: { Zone } = {}
	-- A character is 2 studs wide: half of that is the least it goes by with.
	for _, solid in ZoneRules.grown(solids, 1) do
		local holds = WorldLayout.inRectangle(from, solid.center, solid.size)
			or WorldLayout.inRectangle(to, solid.center, solid.size)
		if not holds then
			table.insert(others, solid)
		end
	end
	local met = crossed(way, others, 0)
	if #met == 0 then
		return ""
	end
	local solid = others[met[1]]
	return `({from.x}, {from.z}) to ({to.x}, {to.z}) through ({solid.center.x}, {solid.center.z}); `
end

describe("PathRules.fixed", function()
	it(
		"has the pieces of the map, the treadmill and the cart of every plot, and the walls",
		function()
			local fixed = PathRules.fixed()
			local function has(solid: Zone): boolean
				for _, other in fixed do
					if other.center.x == solid.center.x and other.center.z == solid.center.z then
						return other.size.x == solid.size.x and other.size.z == solid.size.z
					end
				end
				return false
			end
			for index = 1, World.PlotCount do
				local plot = WorldLayout.plot(index)
				expect(has({ center = plot.treadmill, size = plot.treadmillSize })).toBe(true)
				expect(has({ center = plot.cart, size = plot.cartSize })).toBe(true)
			end
			for _, solid in LandmarkRules.solids(nil, Landmarks, MapPieces) do
				expect(has(solid)).toBe(true)
			end
			-- Nobody is led out of the map.
			expect(ZoneRules.isClear({ x = -WorldLayout.rowWidth() / 2 - 1, z = 0 }, fixed)).toBe(
				false
			)
		end
	)
end)

describe("PathRules in the tutorial", function()
	it("takes a player of every plot to each beast it points at and back, on 20 seeds", function()
		local faults = ""
		local straight = 0
		for seed = 1, SEEDS do
			local spawns = SpawnRules.points(seed, "Meadow")
			for at, spawn in spawns do
				local species = spawn.species
				if species ~= Tutorial.FirstSpecies and species ~= Tutorial.RareSpecies then
					continue
				end
				local solids = solidsOf(spawns, spawn.point)
				-- The plots take turns: each seed has beasts enough for all of them.
				local plot = WorldLayout.plot((at + seed) % World.PlotCount + 1)
				faults ..= faultOf(plot.spawn, spawn.point, solids)
				faults ..= faultOf(spawn.point, plot.delivery.center, solids)
				straight += math.min(#crossed({ plot.spawn, spawn.point }, solids, 1), 1)
			end
		end
		expect(faults).toBe("")
		-- The straight line of before does go through something.
		expect(straight).toBeGreaterThan(20)
	end)

	it("takes them between the spots of their own plot", function()
		local faults = ""
		for index = 1, World.PlotCount do
			local plot = WorldLayout.plot(index)
			local upgrades = assert(StandRules.spot(index, "Upgrades"), "expected a stand").center
			local spots =
				{ plot.spawn, plot.delivery.center, plot.plate.center, plot.treadmill, upgrades }
			for _, from in spots do
				for _, to in spots do
					faults ..= faultOf(from, to, PathRules.fixed())
				end
			end
		end
		expect(faults).toBe("")
	end)
end)
