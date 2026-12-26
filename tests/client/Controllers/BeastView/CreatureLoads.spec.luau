--!strict
-- Tests for how the meshes of the creatures come: all those of one at once, a few creatures at a time and those the
-- player meets first before the others, whatever becomes of the ones that fail or never answer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)
local FakeSleeper = require(ReplicatedStorage.Tests.fakes.FakeSleeper)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BeastView = StarterPlayer.StarterPlayerScripts.Client.Controllers.BeastView

-- Required again in every test, after the modules are reset, so that each starts without drawings.
local CreatureDrawings = require(BeastView.CreatureDrawings)
local warnings: { string }
local ready: { string }
local failing: string?

beforeEach(function()
	jest.resetModules()
	warnings, ready, failing = {}, {}, nil
end)

-- Boots with meshes that come once `arrive` is called; returns those asked for until then.
local function bootSlow(those: { [string]: typeof(FakeCreature) }): ({ string }, () -> ())
	local asked: { string }, hasCome = {}, false
	-- Of this test alone: what fails is asked for again seconds later, when another one goes on.
	local broken, told, came = failing, warnings, ready
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = those,
		createMeshPart = function(meshId: string): BasePart
			table.insert(asked, meshId)
			while not hasCome do
				task.wait()
			end
			if meshId == broken then
				error("no such mesh")
			end
			return Instance.new("MeshPart")
		end,
		warn = function(message: string)
			table.insert(told, message)
		end,
	})
	CreatureDrawings.load(function(species: string)
		table.insert(came, species)
	end)
	return asked, function()
		hasCome = true
	end
end

describe("CreatureTemplates of meshes that take a moment", function()
	it("asks for all those of a creature at once: one after another they took seconds", function()
		local asked, arrive = bootSlow({ meadow_common = FakeSleeper })
		-- Its two far meshes, its sleeping body and what glows on it.
		expect(#asked).toBe(#FakeSleeper.Pieces + 4)
		expect(ready).toEqual({})
		arrive()
		Stage.waitFor(function(): boolean
			return #ready > 0
		end)
		expect(CreatureDrawings.has("meadow_common")).toBe(true)
	end)

	it("says once that the creature keeps its blocks when one of them fails", function()
		failing = FakeSleeper.FarStandMeshId
		local _, arrive = bootSlow({ meadow_common = FakeSleeper })
		arrive()
		Stage.waitFor(function(): boolean
			return #warnings > 0
		end)
		task.wait()
		expect(#warnings).toBe(1)
		expect(ready).toEqual({})
		expect(CreatureDrawings.has("meadow_common")).toBe(false)
	end)
end)

describe("CreatureTemplates of many creatures", function()
	-- As the player meets them; the last one is of no biome.
	local ORDER = { "meadow_common", "meadow_rare", "swamp_common", "volcano_common", "plain" }

	local function bootMany(): ({ string }, () -> ())
		local those = {}
		for _, species in ORDER do
			-- Reason: the fake is read-only by type; a copy with a mesh of its own is built loosely.
			local copy: any = table.clone(FakeCreature)
			copy.FarSleepMeshId = species
			those[species] = copy
		end
		return bootSlow(those)
	end

	it("asks for a few at a time, so that the pieces of the map do not wait for them", function()
		local asked, arrive = bootMany()
		task.wait()
		local count = #asked
		arrive()
		expect(count).toBe(CreatureView.LoadedAtOnce * (#FakeCreature.Pieces + 2))
	end)

	it("brings first those the player meets first", function()
		local asked, arrive = bootMany()
		arrive()
		Stage.waitFor(function(): boolean
			return #ready == #ORDER
		end)
		local order = {}
		for _, meshId in asked do
			if table.find(ORDER, meshId) then
				table.insert(order, meshId)
			end
		end
		expect(order).toEqual(ORDER)
	end)

	it("goes on with the rest after one that fails", function()
		failing = FakeCreature.FarStandMeshId
		local _, arrive = bootMany()
		arrive()
		Stage.waitFor(function(): boolean
			return #warnings == #ORDER
		end)
		expect(ready).toEqual({})
	end)
end)

-- Boots with creatures whose meshes named in `never` do not answer, and those of `once` fail the first time.
-- Returns the meshes asked for.
local function bootBad(
	those: { [string]: typeof(FakeCreature) },
	never: { [string]: boolean },
	once: { [string]: boolean }
): { string }
	local asked: { string } = {}
	local told, came = warnings, ready
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = those,
		heldSeconds = 0.1,
		createMeshPart = function(meshId: string): BasePart
			table.insert(asked, meshId)
			while never[meshId] do
				task.wait()
			end
			if once[meshId] then
				once[meshId] = nil
				error("not this time")
			end
			return Instance.new("MeshPart")
		end,
		warn = function(message: string)
			table.insert(told, message)
		end,
	})
	CreatureDrawings.load(function(species: string)
		table.insert(came, species)
	end)
	return asked
end

-- FakeCreature with a far mesh of its own, `meshId`.
local function lyingAs(meshId: string): typeof(FakeCreature)
	-- Reason: the fake is read-only by type; a copy with another mesh is built loosely.
	local copy: any = table.clone(FakeCreature)
	copy.FarSleepMeshId = meshId
	return copy
end

describe("CreatureTemplates of meshes that do not come", function()
	it("does not keep the others in blocks for those that never answer", function()
		local never: { [string]: boolean } = { stuck = true }
		-- As many as there are places, and the first ones in the order.
		bootBad({
			meadow_common = lyingAs("stuck"),
			meadow_uncommon = lyingAs("stuck"),
			meadow_rare = lyingAs("stuck"),
			meadow_epic = lyingAs("stuck"),
			volcano_common = FakeCreature,
		}, never, {})
		Stage.waitFor(function(): boolean
			return #ready > 0
		end)
		expect(ready).toEqual({ "volcano_common" })
		-- And the log hears of each.
		expect(#warnings).toBe(4)
		never.stuck = nil
	end)

	it("asks again for the one that failed, and only for that one", function()
		local asked = bootBad({ meadow_common = lyingAs("shy") }, {}, { shy = true })
		expect(#warnings).toBe(1)
		expect(ready).toEqual({})
		Stage.waitFor(function(): boolean
			return #ready > 0
		end)
		expect(ready).toEqual({ "meadow_common" })
		expect(#warnings).toBe(1)
		expect(#asked).toBe(#FakeCreature.Pieces + 2 + 1)
	end)
end)
