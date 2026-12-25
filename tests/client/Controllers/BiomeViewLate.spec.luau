--!strict
-- Tests for BiomeView when something gets to the client late: the parts of the server, a mesh, or what
-- grows where a beast already lies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomeLooks = require(ReplicatedStorage.Shared.Config.BiomeLooks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local BiomeSteps = require(ReplicatedStorage.Tests.client.Controllers.BiomeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than the client waits for a mesh before it draws the rest, in seconds.
local TOO_LONG = 11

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

-- Boots the client again as in the middle of a game, with the meshes that `createMeshPart` makes.
local function reboot(createMeshPart: ((meshId: string) -> BasePart)?)
	ClientHarness.destroy(harness)
	jest.resetModules()
	harness = ClientHarness.new()
	harness.mapPieces = MapPieces
	-- Without a player nothing is too far to be drawn.
	harness.ownPosition = nil
	harness.createMeshPart = createMeshPart
	ClientHarness.boot(harness)
	task.wait()
end

local function frames(count: number)
	for _ = 1, count do
		ClientHarness.advance(harness, 1 / 60)
	end
end

-- How many rocks of `model` show the box of the server.
local function bareRocks(model: Model): number
	local count = 0
	for _, child in model:GetChildren() do
		if child.Name == "Rock" and (child :: BasePart).LocalTransparencyModifier == 0 then
			count += 1
		end
	end
	return count
end

-- What stands in the field of Canyon at `place`, if it is drawn already.
local function partAt(place: Vector3): BasePart?
	for _, part in fieldOf("Canyon") do
		if (part.Position - place).Magnitude < 0.01 then
			return part
		end
	end
	return nil
end

describe("BiomeView and what comes late", function()
	it("waits for every part of the biome to get here, or its rocks would stay bare", function()
		local model = biome("Canyon")
		local late: { Instance } = {}
		for _, child in model:GetChildren() do
			if child.Name == "Rock" then
				table.insert(late, child)
			end
		end
		local count = #model:GetChildren()
		for _, rock in late do
			rock.Parent = nil
		end
		model:SetAttribute("Built", count)
		task.wait()
		ClientHarness.advance(harness, 1 / 60)
		expect(#dressingOf("Canyon")).toBe(0)

		for _, rock in late do
			rock.Parent = model
		end
		build(model)

		expect(#partsAs("Canyon", BiomeLooks.Canyon.Rocks)).toBe(#late)
	end)
end)

describe("BiomeView and the slow meshes", function()
	it("shows the box of a rock until its boulder is here, and for good if it never is", function()
		local waiting: { thread } = {}
		local rocks = BiomeLooks.Canyon.Rocks
		local missing = MapPieces[rocks[1]].MeshId
		local late: { [string]: boolean } = {}
		for index = 2, #rocks do
			late[MapPieces[rocks[index]].MeshId] = true
		end
		reboot(function(meshId: string): BasePart
			if meshId == missing then
				error("no such mesh")
			elseif late[meshId] then
				table.insert(waiting, coroutine.running())
				coroutine.yield()
			end
			return Instance.new("Part")
		end)
		ClientHarness.advance(harness, TOO_LONG)
		local model = biome("Canyon")
		build(model)
		local all = #SpawnRules.rocks(BiomeSteps.SEED, "Canyon")
		expect(bareRocks(model)).toBe(all)

		for _, asked in waiting do
			task.spawn(asked)
		end
		frames(5)

		local drawn = #partsAs("Canyon", rocks)
		expect(drawn > 0).toBe(true)
		expect(bareRocks(model)).toBe(all - drawn)
	end)
end)

describe("BiomeView over a beast that lay down first", function()
	it("hides what is made after the beast lay down", function()
		build(biome("Canyon"))
		local places: { Vector3 } = {}
		for _, part in fieldOf("Canyon") do
			table.insert(places, part.Position)
		end
		reboot()
		-- A clock that runs while it is read: a frame has time for a few pieces, as in the game.
		local clock = harness.clock :: any
		local now = clock.now
		clock.now = function(self: any): number
			self:advance(0.0009)
			return now(self)
		end
		local model = biome("Canyon")
		model:SetAttribute("Built", #model:GetChildren())
		task.wait()
		frames(1)
		local later: Vector3? = nil
		for _, place in places do
			later = if partAt(place) then later else place
		end
		local place = assert(later, "expected some piece not to be made yet")

		ClientHarness.beast(harness, "Sleeping", place * Vector3.new(1, 0, 1) - harness.here)
		task.wait()
		harness.frame:Fire(1)
		expect(partAt(place)).toBeNil()
		clock.now = now
		frames(5)

		local plant = assert(partAt(place), "expected the piece to be made")
		expect(plant.LocalTransparencyModifier).toBe(1)
	end)
end)

describe("BiomeView and how far the player sees", function()
	it(
		"takes the field out of the world from far, brings it back and destroys it with its biome",
		function()
			local model = biome("Canyon")
			build(model)
			local all = #fieldOf("Canyon")
			local plant = fieldOf("Canyon")[1]
			expect(all > 0).toBe(true)

			harness.ownPosition = Vector3.new(0, 3, 0)
			frames(100)
			expect(#fieldOf("Canyon")).toBe(0)
			expect(plant.Parent).never.toBeNil()

			harness.ownPosition = Vector3.new(0, 3, model:GetPivot().Position.Z)
			frames(100)
			expect(#fieldOf("Canyon") > 0).toBe(true)

			harness.ownPosition = Vector3.new(0, 3, 0)
			frames(100)
			model:Destroy()
			task.wait()
			frames(100)
			-- Destroyed, not just out of the world: a part that is kept still has its model.
			expect(plant.Parent).toBeNil()
		end
	)
end)

describe("BiomeView with the whole world to dress", function()
	it("dresses the biomes from the plaza on: the first one is where everybody starts", function()
		local names = WorldLayout.biomes()
		local laid = {}
		-- The farthest comes first.
		for index = #names, 1, -1 do
			table.insert(laid, biome(names[index]))
		end
		local seen: { string } = {}
		local views = assert(harness.viewRoot:FindFirstChild("BiomeViews"), "expected the views")
		for _, model in laid do
			model:SetAttribute("Built", #model:GetChildren())
		end
		task.wait()
		for _, view in views:GetChildren() do
			view.ChildAdded:Once(function()
				table.insert(seen, view.Name)
			end)
		end
		frames(5)
		task.wait()
		expect(seen).toEqual(names)
	end)
end)
