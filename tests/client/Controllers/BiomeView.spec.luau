--!strict
-- Tests for BiomeView: each client dresses the biomes the server has built without adding anything a
-- player can bump into, hit or touch, and keeps off what the rules measure (R001-T069).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local BiomeSteps = require(ReplicatedStorage.Tests.client.Controllers.BiomeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SEED = BiomeSteps.SEED
-- About how many parts a biome may add, and how many more each of its potholes: these cost the phone no draw
-- call (specs/011-tercer-ciclo/ah-hoyos.md).
local BUDGET, HOLE_BUDGET = 330, 5

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	-- Without a player nothing is too far to be drawn.
	harness.ownPosition = nil
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function biome(name: string): Model
	return BiomeSteps.biome(harness, name)
end

local function build(model: Model)
	BiomeSteps.build(harness, model)
end

local function dressingOf(name: string): { BasePart }
	return BiomeSteps.dressingOf(harness, name)
end

local function partsAs(name: string, pieces: { string }): { BasePart }
	return BiomeSteps.partsAs(harness, name, pieces)
end

local function fieldOf(name: string): { BasePart }
	return BiomeSteps.fieldOf(harness, name)
end

-- The rock of `rocks` that is nearest to `part`, over the ground.
local function rockUnder(part: BasePart, rocks: { BasePart }): BasePart
	local best, least = rocks[1], math.huge
	for _, rock in rocks do
		local off = ((rock.Position - part.Position) * Vector3.new(1, 0, 1)).Magnitude
		if off < least then
			best, least = rock, off
		end
	end
	return best
end

describe("BiomeView", function()
	it("dresses a biome once the server says it is built", function()
		local model = biome("Meadow")
		task.wait()
		ClientHarness.advance(harness, 1 / 60)
		expect(#dressingOf("Meadow")).toBe(0)

		build(model)

		expect(#dressingOf("Meadow") > 100).toBe(true)
	end)

	it("adds nothing solid, loose or heavy to any biome", function()
		for _, name in WorldLayout.biomes() do
			build(biome(name))
			local parts = dressingOf(name)
			expect(#parts).toBeGreaterThan(100)
			local holes = #SpawnRules.potholes(SEED, name)
			expect(#parts).toBeLessThanOrEqual(BUDGET + HOLE_BUDGET * holes)
			for _, part in parts do
				expect({
					part.Anchored,
					part.CanCollide,
					part.CanQuery,
					part.CanTouch,
				}).toEqual({ true, false, false, false })
			end
			for _, part in fieldOf(name) do
				expect({ part.Name, part.CastShadow }).toEqual({ part.Name, false })
			end
		end
	end)

	it("drops the dressing of a biome that goes away", function()
		local model = biome("Swamp")
		build(model)
		expect(#dressingOf("Swamp") > 0).toBe(true)

		model:Destroy()
		task.wait()

		expect(#dressingOf("Swamp")).toBe(0)
	end)
end)

describe("BiomeView over what the rules measure", function()
	it("grows nothing on a rock, a lane, mud or a pothole", function()
		for _, name in WorldLayout.biomes() do
			build(biome(name))
			local taken = SpawnRules.rocks(SEED, name)
			for _, kind in { "lanes", "mud", "potholes" } do
				local zones = (SpawnRules :: any)[kind](SEED, name)
				table.move(zones, 1, #zones, #taken + 1, taken)
			end
			for _, part in fieldOf(name) do
				local at = { x = part.Position.X, z = part.Position.Z }
				expect({ part.Name, ZoneRules.isClear(at, taken) }).toEqual({ part.Name, true })
			end
		end
	end)
end)

describe("BiomeView and the parts of the server", function()
	it("hides the box of a rock behind a boulder just as big", function()
		local model = biome("Canyon")
		build(model)
		local rocks: { BasePart } = {}
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") and child.Name == "Rock" then
				expect(child.LocalTransparencyModifier).toBe(1)
				table.insert(rocks, child)
			end
		end
		expect(#rocks).toBe(#SpawnRules.rocks(SEED, "Canyon"))
		local boulders = partsAs("Canyon", BiomeLooks.Canyon.Rocks)
		expect(#boulders).toBe(#rocks)
		for _, boulder in boulders do
			local rock = rockUnder(boulder, rocks)
			local top = boulder.Position.Y + boulder.Size.Y / 2
			expect(boulder.Size.X).toBeCloseTo(rock.Size.X, 3)
			expect(boulder.Size.Z).toBeCloseTo(rock.Size.Z, 3)
			expect(top).toBeCloseTo(rock.Position.Y + rock.Size.Y / 2, 3)
		end
	end)
end)

describe("BiomeView over the ground", function()
	it("covers the mud with a pool as wide", function()
		local model = biome("Swamp")
		build(model)
		local wide = 0
		for _, child in model:GetChildren() :: { any } do
			if child.Name == "Mud" then
				expect(child.LocalTransparencyModifier).toBe(1)
				wide += child.Size.X
			end
		end
		local pools = 0
		for _, part in partsAs("Swamp", { "MudPool" }) do
			pools += part.Size.X
		end
		expect(pools).toBeCloseTo(wide, 3)
	end)

	it("leaves the server's parts where they are", function()
		local model = biome("Canyon")
		local before = {}
		for index, part in model:GetChildren() :: { any } do
			before[index] = { part.CFrame, part.Size, part.CanCollide, part.CanQuery }
		end
		build(model)
		expect(#dressingOf("Canyon") > 0).toBe(true)

		for index, part in model:GetChildren() :: { any } do
			expect({ part.CFrame, part.Size, part.CanCollide, part.CanQuery }).toEqual(
				before[index]
			)
		end
	end)
end)

-- How much light `color` gives, from 0 to 1.
local function lightOf(color: Color3): number
	return 0.3 * color.R + 0.59 * color.G + 0.11 * color.B
end

-- What of a pothole lies over `hole`, by name.
local function pitOf(parts: { BasePart }, hole: BasePart): { [string]: { BasePart } }
	local found: { [string]: { BasePart } } = { Rim = {}, Deep = {}, Clod = {} }
	for _, part in parts do
		local off = part.Position - hole.Position
		local isIn = math.abs(off.X) <= hole.Size.X / 2 and math.abs(off.Z) <= hole.Size.Z / 2 + 0.5
		if BiomeSteps.isOfHole(part) and isIn then
			table.insert(found[part.Name], part)
		end
	end
	return found
end

describe("BiomeView over a pothole", function()
	it("opens it: near black inside, in dug earth, with clods that stand round it", function()
		for _, name in WorldLayout.biomes() do
			local model = biome(name)
			build(model)
			local parts, ground = dressingOf(name), lightOf(Biomes[name].Color)
			for _, hole in model:GetChildren() :: { any } do
				-- The rows of Canyon are so close that the clods of one lie in the next.
				if hole.Name ~= "Pothole" or name == "Canyon" then
					continue
				end
				local pit = pitOf(parts, hole)
				expect({ #pit.Deep, #pit.Rim, #pit.Clod }).toEqual({ 1, 1, 3 })
				local deep, rim = pit.Deep[1], pit.Rim[1]
				expect(lightOf(deep.Color)).toBeLessThan(ground / 4)
				-- What trips is the pothole: the dark says no more and little less.
				expect(deep.Size.X).toBeLessThan(hole.Size.X)
				expect(deep.Size.X).toBeGreaterThanOrEqual(hole.Size.X / 2)
				expect(rim.Size.X).toBeGreaterThan(hole.Size.X)
				for _, clod in pit.Clod do
					local isWhole = hole.Size.X == Biomes[name].Potholes.Width
					expect(clod.Position.Y + clod.Size.Y / 2).toBeGreaterThan(
						if isWhole then 0.3 else 0
					)
				end
			end
		end
	end)

	it("opens every pothole of every biome", function()
		for _, name in WorldLayout.biomes() do
			build(biome(name))
			local count: { [string]: number } = { Rim = 0, Deep = 0, Clod = 0 }
			for _, part in dressingOf(name) do
				if BiomeSteps.isOfHole(part) then
					count[part.Name] += 1
				end
			end
			local holes = #SpawnRules.potholes(SEED, name)
			expect(count).toEqual({ Rim = holes, Deep = holes, Clod = 3 * holes })
		end
	end)
end)

describe("BiomeView over a pothole that a wall cuts", function()
	it("draws a sliver no bigger than what trips", function()
		local model = Instance.new("Model")
		model.Name = "Meadow"
		local hole = Instance.new("Part")
		hole.Name, hole.Anchored = "Pothole", true
		hole.Size, hole.Position = Vector3.new(1, 1, 4), Vector3.new(90, 0, -100)
		hole.Parent = model
		CollectionService:AddTag(model, "Biome")
		model.Parent = harness.serverRoot
		build(model)
		local drawn = 0
		for _, part in dressingOf("Meadow") do
			if BiomeSteps.isOfHole(part) then
				drawn += 1
				local reach = math.abs(part.Position.X - 90) + part.Size.X / 2
				expect({ part.Name, reach <= 1 }).toEqual({ part.Name, true })
			end
		end
		expect(drawn).toBe(5)
	end)
end)

describe("BiomeView twice", function()
	it("draws the same decoration for the same world", function()
		local function places(): { CFrame }
			local model = biome("Canyon")
			build(model)
			local found = {}
			for _, part in dressingOf("Canyon") do
				table.insert(found, part.CFrame)
			end
			model:Destroy()
			task.wait()
			return found
		end
		expect(places()).toEqual(places())
	end)
end)

describe("BiomeView in the field", function()
	it("plants the pieces of the field that are clear of what the seed laid", function()
		build(biome("Meadow"))
		local taken = SpawnRules.potholes(SEED, "Meadow")
		local expected = 0
		for _, landmark in LandmarkRules.field("Meadow", Landmarks, MapPieces) do
			local room = 2 * MapPieces[landmark.Piece].Room
			local at = { x = landmark.At.X, z = landmark.At.Z }
			if ZoneRules.isApart({ center = at, size = { x = room, z = room } }, taken) then
				expected += 1
			end
		end
		local planted = 0
		for _, part in fieldOf("Meadow") do
			planted += if part.Name == "Body" then 1 else 0
		end
		expect(expected > 50).toBe(true)
		expect(planted).toBe(expected)
	end)

	it("draws nothing past the walls", function()
		for _, name in WorldLayout.biomes() do
			build(biome(name))
			local strip = WorldLayout.biome(name)
			local center = { x = 0, z = -(strip.start + strip.length / 2) }
			for _, part in dressingOf(name) do
				local middle = { x = part.Position.X, z = part.Position.Z }
				local size = { x = strip.width, z = strip.length }
				expect(WorldLayout.inRectangle(middle, center, size)).toBe(true)
			end
		end
	end)
end)

-- The first thing that grows in the field of Canyon.
local function standing(): BasePart
	return assert(fieldOf("Canyon")[1], "expected something in the field")
end

local function beastAt(place: Vector3): Model
	return ClientHarness.beast(harness, "Sleeping", place * Vector3.new(1, 0, 1) - harness.here)
end

local function look()
	task.wait()
	harness.frame:Fire(1)
end

describe("BiomeView round a beast that lies in the world", function()
	it("hides what stands through it, and shows it again when the beast goes", function()
		build(biome("Canyon"))
		local plant = standing()
		expect(plant.LocalTransparencyModifier).toBe(0)

		local beast = beastAt(plant.Position)
		look()
		expect(plant.LocalTransparencyModifier).toBe(1)

		beast:SetAttribute("State", "Carried")
		look()
		expect(plant.LocalTransparencyModifier).toBe(0)
	end)

	it("waits for both of two beasts, and leaves alone what is far from them", function()
		build(biome("Canyon"))
		local plant = standing()
		local first, second = beastAt(plant.Position), beastAt(plant.Position)
		beastAt(plant.Position + Vector3.new(0, 0, 30))
		look()

		first:Destroy()
		look()
		expect(plant.LocalTransparencyModifier).toBe(1)

		second:Destroy()
		look()
		expect(plant.LocalTransparencyModifier).toBe(0)
	end)
end)
