--!strict
-- Tests for World/Map: the edges of the map, its fallback spawn, the plots and their plates, the
-- potholes of each biome and the frame connection that builds it all.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Config = require(ReplicatedStorage.Shared.Config.World)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- More frames than the map needs, at the pace of the fake clock below.
local FRAMES_TO_FINISH = 1000
local SEED = 7
-- How close a part must be to where it should be, in studs.
local CLOSE = 0.01
-- Under this height, in studs, a solid part is a ledge: a player steps over it, a cart does not.
local LEDGE = 0.5

local h: ServerHarness.Harness?
local now: number

-- Boots World with a root for its map. Every look at the clock costs a millisecond.
local function boot(): ServerHarness.Harness
	local harness = ServerHarness.boot({
		modules = { "PlayerSession", "PlayerStateSync", "World" },
		world = true,
		seed = SEED,
	})
	h = harness
	jest.spyOn(harness.clock, "now").mockImplementation(function(): number
		now += 0.001
		return now
	end)
	return harness
end

local function finishBuilding(harness: ServerHarness.Harness)
	for _ = 1, FRAMES_TO_FINISH do
		harness.frame:Fire(1 / 60)
	end
end

local function mapOf(harness: ServerHarness.Harness): Instance
	return assert(harness.root:FindFirstChild("World"), "expected the map under the root")
end

local function partsNamed(map: Instance, name: string): { BasePart }
	local found = {}
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") and item.Name == name then
			table.insert(found, item)
		end
	end
	return found
end

local function touches(part: BasePart, point: Vector3): boolean
	local offset = part.CFrame:PointToObjectSpace(point)
	return math.abs(offset.X) <= part.Size.X / 2 + CLOSE
		and math.abs(offset.Y) <= part.Size.Y / 2 + CLOSE
		and math.abs(offset.Z) <= part.Size.Z / 2 + CLOSE
end

-- Points along the inner face of each wall the map needs: both ends and the middle, halfway up.
local function edgePoints(): { { Vector3 } }
	local base, stages = WorldLayout.base(), WorldLayout.stages()
	local wide, narrow = base.size.x / 2, stages.size.x / 2
	local back = base.center.z + base.size.z / 2
	local step = base.center.z - base.size.z / 2
	local far = stages.center.z - stages.size.z / 2
	local y = Config.EdgeHeight / 2 - 1
	local function side(ax: number, az: number, bx: number, bz: number): { Vector3 }
		local a, b = Vector3.new(ax, y, az), Vector3.new(bx, y, bz)
		return { a, b, a:Lerp(b, 0.5) }
	end
	return {
		side(-wide, back, wide, back),
		side(-wide, step, -wide, back),
		side(wide, step, wide, back),
		side(-wide, step, -narrow, step),
		side(narrow, step, wide, step),
		side(-narrow, far, -narrow, step),
		side(narrow, far, narrow, step),
		side(-narrow, far, narrow, far),
	}
end

local function isWalled(walls: { BasePart }, points: { Vector3 }): boolean
	for _, wall in walls do
		local all = true
		for _, point in points do
			all = all and touches(wall, point)
		end
		if all then
			return true
		end
	end
	return false
end

beforeEach(function()
	-- The services keep their state in the module, so every test loads a fresh copy.
	jest.resetModules()
	h = nil
	now = 0
end)

afterEach(function()
	if h then
		ServerHarness.destroy(h)
	end
end)

describe("World/Map edges", function()
	it("closes the map with a wall on every side", function()
		local harness = boot()
		finishBuilding(harness)

		local walls = partsNamed(mapOf(harness), "Wall")
		expect(#walls).toBe(8)
		for _, wall in walls do
			expect({ wall.Transparency, wall.CanCollide, wall.CanQuery }).toEqual({ 1, true, false })
			expect(wall.Size.Y).toBe(Config.EdgeHeight)
		end
		for _, side in edgePoints() do
			expect(isWalled(walls, side)).toBe(true)
		end
	end)

	it("has a SpawnLocation in the plaza before the first frame", function()
		local harness = boot()

		local spawn = mapOf(harness):FindFirstChildWhichIsA("SpawnLocation", true)
		assert(spawn, "expected a SpawnLocation")
		expect(spawn.Neutral).toBe(true)
		expect(spawn.Position.X).toBeCloseTo(0, 3)
		expect(spawn.Position.Z).toBeCloseTo(-Config.PlazaDepth / 2, 3)
	end)
end)

-- How many pieces of ground a cart can stand on have their top at the height 0 over (x, z).
local function levelsAt(map: Instance, x: number, z: number): number
	local count = 0
	for _, name in { "Row", "Ground", "Plaza" } do
		for _, part in partsNamed(map, name) do
			local offset = part.Position - Vector3.new(x, 0, z)
			local isOver = math.abs(offset.X) < part.Size.X / 2
				and math.abs(offset.Z) < part.Size.Z / 2
			if isOver and math.abs(offset.Y + part.Size.Y / 2) < 0.001 then
				count += 1
			end
		end
	end
	return count
end

-- Whether a cart goes through `part`: what is furniture stops characters alone.
local function letsCartsThrough(part: BasePart): boolean
	return part.CollisionGroup == Config.FurnitureGroup
end

describe("World/Map row", function()
	it("is level from wall to wall, so a cart between two plots has no edge to catch on", function()
		local map = mapOf(boot())
		local half = WorldLayout.bounds().size.x / 2

		-- One piece of ground everywhere: with two at the same height, they flicker.
		for x = -half + 0.5, half - 0.5 do
			expect({ x = x, levels = levelsAt(map, x, Config.PlotDepth / 2) }).toEqual({
				x = x,
				levels = 1,
			})
		end
	end)

	it("has no solid part with its top just over the ground, where a cart catches", function()
		local harness = boot()
		finishBuilding(harness)

		local ledges = {}
		for _, item in mapOf(harness):GetDescendants() do
			if item:IsA("BasePart") and item.CanCollide and not letsCartsThrough(item) then
				local top = item.Position.Y + item.Size.Y / 2
				-- A top within a thousandth of the ground is level with it.
				if top > 0.001 and top < LEDGE then
					ledges[item.Name] = top
				end
			end
		end
		expect(ledges).toEqual({})
	end)
end)

describe("World/Map landmarks", function()
	it("makes solid what a character walks round, unseen and open to carts", function()
		local harness = boot()
		finishBuilding(harness)

		local solids = partsNamed(mapOf(harness), "Landmark")
		local boxes = LandmarkRules.boxes(Landmarks, MapPieces)
		expect(#solids).toBe(#boxes)
		for _, solid in solids do
			expect({
				solid.CanCollide,
				solid.CanQuery,
				solid.CanTouch,
				solid.Anchored,
				solid.Transparency,
				solid.CollisionGroup,
			}).toEqual({ true, false, false, true, 1, Config.FurnitureGroup })
		end
	end)

	it("covers the ground with studs", function()
		local harness = boot()
		finishBuilding(harness)

		for _, name in { "Row", "Lane" } do
			for _, part in partsNamed(mapOf(harness), name) do
				expect(part.MaterialVariant).toBe(Config.StudVariant)
			end
		end
		for _, biome in WorldLayout.biomes() do
			local strip = assert(mapOf(harness):FindFirstChild(biome), `expected {biome}`)
			expect(partsNamed(strip, "Ground")[1].MaterialVariant).toBe(Config.StudVariant)
		end
	end)
end)

describe("World/Map signs", function()
	it(
		"hangs the sign over the heads, at the mouth of the plot, for nobody to bump into",
		function()
			local harness = boot()
			finishBuilding(harness)

			for index = 1, Config.PlotCount do
				local plot =
					assert(mapOf(harness):FindFirstChild(`Plot{index}`), "expected the plot")
				local sign = partsNamed(plot, "Sign")[1]
				expect(sign.Position.X).toBeCloseTo(WorldLayout.plot(index).origin.x, 3)
				expect(sign.Position.Y - sign.Size.Y / 2 > 9).toBe(true)
				expect(sign.CanCollide).toBe(false)
			end
		end
	)
end)

describe("World/Map plots", function()
	it("tags each plot with its index and lays a plate of golden studs", function()
		local harness = boot()
		finishBuilding(harness)

		for index = 1, Config.PlotCount do
			local plot = mapOf(harness):FindFirstChild(`Plot{index}`)
			assert(plot, "expected every plot")
			expect(CollectionService:HasTag(plot, "Plot")).toBe(true)
			expect(plot:GetAttribute("PlotIndex")).toBe(index)
			local plate = plot:FindFirstChild("Plate")
			assert(plate and plate:IsA("BasePart"), "expected a plate on every plot")
			local zone = WorldLayout.plot(index).plate
			expect(plate.Material).never.toBe(Enum.Material.Neon)
			expect(plate.MaterialVariant).toBe(Config.StudVariant)
			expect({ plate.Position.X, plate.Position.Z }).toEqual({
				zone.center.x,
				zone.center.z,
			})
			expect({ plate.Size.X, plate.Size.Z }).toEqual({ zone.size.x, zone.size.z })
			expect({ plate.CanCollide, plate.CanTouch, plate.CanQuery }).toEqual({
				false,
				false,
				false,
			})
		end
	end)
end)

describe("World/Map treadmills", function()
	it("leaves the treadmill's spot to the one model of World/TreadmillShow", function()
		local harness = boot()
		finishBuilding(harness)

		for index = 1, Config.PlotCount do
			local plot = mapOf(harness):FindFirstChild(`Plot{index}`)
			assert(plot, "expected every plot")
			local named: { Instance } = {}
			for _, child in plot:GetChildren() do
				if child.Name == "Treadmill" then
					table.insert(named, child)
				end
			end
			expect(#named).toBe(1)
			expect(named[1]:IsA("Model")).toBe(true)
		end
	end)
end)

describe("World/Map biomes for the clients", function()
	it("says a biome is built only with its last part, and keeps it on every client", function()
		local harness = boot()
		local strip = assert(mapOf(harness):FindFirstChild("Canyon"), "expected Canyon")
		assert(strip:IsA("Model"), "expected a model")
		expect(CollectionService:HasTag(strip, "Biome")).toBe(true)
		expect(strip.ModelStreamingMode).toBe(Enum.ModelStreamingMode.Persistent)
		expect(strip:GetAttribute("Built")).toBeNil()

		finishBuilding(harness)

		expect(strip:GetAttribute("Built")).toBe(#strip:GetChildren())
	end)

	it("marks the lane of each wild beast with something nobody bumps into", function()
		local harness = boot()
		finishBuilding(harness)

		for _, biome in WorldLayout.biomes() do
			local strip = assert(mapOf(harness):FindFirstChild(biome), `expected {biome}`)
			local lanes = partsNamed(strip, "Lane")
			expect(#lanes).toBe(#SpawnRules.lanes(SEED, biome))
			for index, zone in SpawnRules.lanes(SEED, biome) do
				local lane = lanes[index]
				expect(lane.Position.X).toBeCloseTo(zone.center.x, 2)
				expect(lane.Size.X).toBeCloseTo(zone.size.x, 2)
				expect({ lane.CanCollide, lane.CanTouch, lane.CanQuery }).toEqual({
					false,
					false,
					false,
				})
			end
		end
	end)
end)

describe("World/Map potholes and pace", function()
	it("draws the ground and the potholes of the seed of each biome", function()
		local harness = boot()
		finishBuilding(harness)

		for _, biome in WorldLayout.biomes() do
			local strip = assert(mapOf(harness):FindFirstChild(biome), `expected {biome}`)
			local ground = partsNamed(strip, "Ground")
			local marks = partsNamed(strip, "Pothole")
			local zones = SpawnRules.potholes(SEED, biome)
			expect(#ground).toBe(1)
			expect(ground[1].Color).toEqual(Biomes[biome].Color)
			expect(#marks).toBe(#zones)
			for _, mark in marks do
				expect(mark.Color).toEqual(BiomeLooks[biome].Hole.Wall)
			end
			for _, zone in zones do
				local at = Vector3.new(zone.center.x, 0.04, zone.center.z)
				local found = false
				for _, mark in marks do
					found = found or (touches(mark, at) and not mark.CanCollide)
				end
				expect(found).toBe(true)
			end
		end
	end)

	it("lets go of its frame connection once the map is built", function()
		-- World loads this same copy of Trove: the modules were reset before this test. The package
		-- exports only `new`; its methods live on the metatable of every trove.
		local Trove = require(ReplicatedStorage.Packages.Trove)
		local connect = jest.spyOn(getmetatable(Trove.new()), "Connect")
		local harness = boot()
		-- World boots after PlayerStateSync, so its connection to the frame is the last one.
		local frameConnection
		for index, call in connect.mock.calls do
			if call[2] == harness.frame then
				frameConnection = connect.mock.results[index].value
			end
		end
		assert(frameConnection, "expected World to connect to the frame")
		expect(frameConnection.Connected).toBe(true)

		finishBuilding(harness)

		expect(frameConnection.Connected).toBe(false)
	end)
end)
