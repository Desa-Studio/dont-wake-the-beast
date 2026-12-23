--!strict
-- Tests for BiomeView: each client dresses the biomes the server has built without adding anything a
-- player can bump into, hit or touch, and keeps off what the rules measure (R001-T069).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local SEED = 7
-- About how many parts a biome may add. Meadow, which goes round the plaza too, adds the most.
local BUDGET = 430
-- What only lies on the ground or covers a part of the server.
local DRESSING = { "Patch", "Skirt", "Rough", "RoughEdge", "Spill", "Wet", "Bubble", "Pad", "Bud" }
-- How high a rock is laid here, half of it over the ground: about as much as the server's.
local ROCK_HEIGHT = 16
local ROCK_SKIN = { "Core", "Shoulder", "Cap", "Chunk" }

local harness: ClientHarness.Harness

beforeEach(function()
	jest.resetModules()
	-- The place of the tests also runs the game: its own map is not the one these tests lay.
	for _, model in CollectionService:GetTagged("Biome") do
		CollectionService:RemoveTag(model, "Biome")
	end
	harness = ClientHarness.new()
	ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function lay(model: Model, name: string, zone: WorldLayout.Zone, height: number)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(zone.size.x, height, zone.size.z)
	part.Position = Vector3.new(zone.center.x, 0, zone.center.z)
	part.Parent = model
end

-- What the server lays for the biome `name`, without the attribute that says it is all there.
local function biome(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local strip = WorldLayout.biome(name)
	local center = { x = 0, z = -(strip.start + strip.length / 2) }
	lay(model, "Ground", { center = center, size = { x = strip.width, z = strip.length } }, 1)
	local laid: { [string]: { WorldLayout.Zone } } = {
		Rock = SpawnRules.rocks(SEED, name),
		Mud = SpawnRules.mud(SEED, name),
		Pothole = SpawnRules.potholes(SEED, name),
		Lane = SpawnRules.lanes(SEED, name),
	}
	for kind, zones in laid do
		for _, zone in zones do
			lay(model, kind, zone, if kind == "Rock" then ROCK_HEIGHT else 1)
		end
	end
	CollectionService:AddTag(model, "Biome")
	model.Parent = harness.serverRoot
	return model
end

-- Says that `model` is built and gives the client the frames to dress it.
local function build(model: Model)
	model:SetAttribute("Built", true)
	task.wait()
	for _ = 1, 5 do
		ClientHarness.advance(harness, 1 / 60)
	end
end

local function dressingOf(name: string): { BasePart }
	local views = harness.viewRoot:FindFirstChild("BiomeViews")
	local view = views and views:FindFirstChild(name)
	return (if view then view:GetChildren() else {}) :: { any }
end

-- How far `part` reaches past the sides of `rock` over the ground, in studs.
local function pastOf(part: BasePart, rock: BasePart): number
	local at, half = part.CFrame, part.Size / 2
	local x, y, z = at.XVector * half.X, at.YVector * half.Y, at.ZVector * half.Z
	local reach = x:Abs() + y:Abs() + z:Abs()
	local past = (at.Position - rock.Position):Abs() + reach - rock.Size / 2
	return math.max(past.X, past.Z)
end

-- How far `part` reaches past the rock of `rocks` it stays closest to.
local function pastNearest(part: BasePart, rocks: { BasePart }): number
	local least = math.huge
	for _, rock in rocks do
		least = math.min(least, pastOf(part, rock))
	end
	return least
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
			expect(#parts).toBeLessThanOrEqual(BUDGET)
			for _, part in parts do
				expect({
					part.Anchored,
					part.CanCollide,
					part.CanQuery,
					part.CanTouch,
					part.CastShadow,
				}).toEqual({ true, false, false, false, false })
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
			for _, part in dressingOf(name) do
				if table.find(DRESSING, part.Name) or table.find(ROCK_SKIN, part.Name) then
					continue
				end
				local at = { x = part.Position.X, z = part.Position.Z }
				expect({ part.Name, ZoneRules.isClear(at, taken) }).toEqual({ part.Name, true })
			end
		end
	end)
end)

describe("BiomeView and the parts of the server", function()
	it("hides the box of a rock behind its boulder, which stays within a stud of it", function()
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
		local pieces = 0
		for _, part in dressingOf("Canyon") do
			if table.find(ROCK_SKIN, part.Name) then
				pieces += 1
				expect({ part.Name, pastNearest(part, rocks) <= 1 }).toEqual({ part.Name, true })
			end
		end
		expect(pieces).toBe(#ROCK_SKIN * #rocks)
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

describe("BiomeView at the edge of the map", function()
	it("marks the walls of every biome from end to end, just outside the ground", function()
		for _, name in WorldLayout.biomes() do
			build(biome(name))
			local strip = WorldLayout.biome(name)
			local covered = { [-1] = 0, [1] = 0 }
			for _, part in dressingOf(name) do
				if string.match(part.Name, "^Edge") == nil then
					continue
				end
				local at = part.Position
				local inside = math.abs(at.X) < strip.width / 2 and at.Z < -strip.start
				expect(inside and at.Z > -(strip.start + strip.length)).toBe(false)
				if math.abs(math.abs(at.X) - strip.width / 2 - 1) < 0.1 then
					local size = part.CFrame:VectorToWorldSpace(part.Size):Abs()
					covered[math.sign(at.X)] += size.Z
				end
			end
			expect({ name, covered[-1] >= strip.length }).toEqual({ name, true })
			expect({ name, covered[1] >= strip.length }).toEqual({ name, true })
		end
	end)
end)

-- How far `part` reaches over the ground of `zone`, in studs, on the axis where it does so least.
local function reachInto(part: BasePart, zone: WorldLayout.Zone): number
	local half = part.CFrame:VectorToWorldSpace(part.Size):Abs() / 2
	local x = half.X + zone.size.x / 2 - math.abs(part.Position.X - zone.center.x)
	local z = half.Z + zone.size.z / 2 - math.abs(part.Position.Z - zone.center.z)
	return math.min(x, z)
end

describe("BiomeView where the plaza is wider than the stages", function()
	it("leaves the plots and the plaza clear", function()
		build(biome("Meadow"))
		local over = {}
		for _, part in dressingOf("Meadow") do
			-- A piece of the edge goes a little past its end, to meet the next one, and the crown of
			-- a tree may lean over the wall.
			local most = if part.Position.Y > 7 then 4 else 1.1
			if reachInto(part, WorldLayout.base()) > most then
				table.insert(over, `{part.Name} at {part.Position}`)
			end
		end
		expect(table.concat(over, "; ")).toBe("")
	end)

	it("marks both shoulders of the plaza and leaves the way into Meadow open", function()
		build(biome("Meadow"))
		local covered: { [string]: { [number]: number } } = {
			EdgeHedge = { [-1] = 0, [1] = 0 },
			EdgeTop = { [-1] = 0, [1] = 0 },
		}
		for _, part in dressingOf("Meadow") do
			local bySide = covered[part.Name]
			if bySide == nil then
				continue
			end
			expect(reachInto(part, WorldLayout.stages())).toBeLessThanOrEqual(1.1)
			if math.abs(part.Position.Z + 61) < 0.1 then
				bySide[math.sign(part.Position.X)] += part.CFrame
					:VectorToWorldSpace(part.Size)
					:Abs().X
			end
		end
		-- Each is 84 studs long, and the top of the hedge has no gap either.
		for _, bySide in covered do
			expect(bySide[-1]).toBeGreaterThanOrEqual(84 - 1e-3)
			expect(bySide[1]).toBeGreaterThanOrEqual(84 - 1e-3)
		end
	end)
end)

-- The trunk of something that stands in the strip of Canyon.
local function standing(): BasePart
	local edge = WorldLayout.biome("Canyon").width / 2
	for _, part in dressingOf("Canyon") do
		if part.Name == "Trunk" and math.abs(part.Position.X) < edge - 4 then
			return part
		end
	end
	error("expected something standing in the strip")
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
		local trunk = standing()
		expect(trunk.LocalTransparencyModifier).toBe(0)

		local beast = beastAt(trunk.Position)
		look()
		expect(trunk.LocalTransparencyModifier).toBe(1)

		beast:SetAttribute("State", "Carried")
		look()
		expect(trunk.LocalTransparencyModifier).toBe(0)
	end)

	it("waits for both of two beasts, and leaves alone what is far from them", function()
		build(biome("Canyon"))
		local trunk = standing()
		local first, second = beastAt(trunk.Position), beastAt(trunk.Position)
		beastAt(trunk.Position + Vector3.new(0, 0, 30))
		look()

		first:Destroy()
		look()
		expect(trunk.LocalTransparencyModifier).toBe(1)

		second:Destroy()
		look()
		expect(trunk.LocalTransparencyModifier).toBe(0)
	end)

	it("hides what is made after the beast lay down", function()
		build(biome("Canyon"))
		local place = standing().Position
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		ClientHarness.boot(harness)

		beastAt(place)
		look()
		build(biome("Canyon"))
		look()

		expect(standing().LocalTransparencyModifier).toBe(1)
	end)
end)
