--!strict
-- Tests for the templates of the creatures that have a model of their own: when a species can
-- be drawn as its creature, when it is left to its blocks, and which of its parts wear a texture.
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
local CreatureTemplates = require(BeastView.CreatureTemplates)
local warnings: { string }
local ready: { string }
local failing: string?
local creatures: { [string]: typeof(FakeCreature) }

local STUDS = FakeCreature.TextureId

local function boot(maxAnimated: number?)
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureTemplates = require(BeastView.CreatureTemplates)
	CreatureDrawings.configure({
		creatures = creatures,
		-- A mesh part, as the game makes: it is the only part that can wear a texture.
		createMeshPart = function(meshId: string): BasePart
			if meshId == failing then
				error("no such mesh")
			end
			local part = Instance.new("MeshPart")
			part.Name = meshId
			return part
		end,
		maxAnimated = maxAnimated,
		warn = function(message: string)
			table.insert(warnings, message)
		end,
	})
	CreatureDrawings.load(function(species: string)
		table.insert(ready, species)
	end)
	task.wait()
end

-- Boots with two species in the same session: the fake, which wears the stud texture, and a
-- copy of it that comes without one, as a low poly creature does.
local function bootBoth()
	-- Reason: the fake is read-only by type; a copy without its texture is built loosely.
	local plain: any = table.clone(FakeCreature)
	plain.Id = "meadow_rare"
	plain.TextureId = ""
	creatures = { meadow_common = FakeCreature, meadow_rare = plain }
	boot()
end

-- The texture of every mesh part of a drawing of `species`, by the name of the part.
local function texturesOf(species: string): { [string]: string }
	local drawing =
		assert(CreatureDrawings.build({ name = "beast", species = species }), "expected a drawing")
	local textures = {}
	for _, child in drawing:GetChildren() do
		if child:IsA("MeshPart") then
			textures[child.Name] = child.TextureID
		end
	end
	return textures
end

-- The templates of the one species there is.
local function templates(): CreatureTemplates.Templates
	return assert((CreatureTemplates.of("meadow_common")), "expected templates")
end

-- The sleeper with another value in one field of its sleeping body.
local function sleeperWith(field: string, value: any): typeof(FakeSleeper)
	-- Reason: the fake is read-only by type; a copy with another field is built loosely.
	local copy: any, asleep: any = table.clone(FakeSleeper), table.clone(FakeSleeper.Asleep :: any)
	asleep[field] = value
	copy.Asleep = asleep
	return copy
end

beforeEach(function()
	jest.resetModules()
	warnings, ready, failing = {}, {}, nil
	creatures = { meadow_common = FakeCreature }
end)

describe("CreatureDrawings templates", function()
	it("tells when a species has its templates", function()
		boot()
		expect(ready).toEqual({ "meadow_common" })
		expect(CreatureDrawings.has("meadow_common")).toBe(true)
		expect(CreatureDrawings.has("swamp_common")).toBe(false)
		expect(CreatureDrawings.has(nil)).toBe(false)
	end)

	it("builds nothing for a species without templates", function()
		boot()
		expect(CreatureDrawings.build({ name = "beast", species = "swamp_common", clip = "Sleep" })).toBeNil()
	end)

	it("leaves a species whose mesh fails without templates, and says so", function()
		failing = "mesh://Head"
		boot()
		expect(CreatureDrawings.has("meadow_common")).toBe(false)
		expect(ready).toEqual({})
		expect(#warnings).toBe(1)
		expect((string.find(warnings[1], "meadow_common", 1, true))).never.toBeNil()
	end)

	it("leaves a species whose data is short of keys without templates, and says so", function()
		-- Reason: the fake is read-only by type; a copy with one bad track is built loosely.
		local short: any = table.clone(FakeCreature)
		local clips: any = table.clone(FakeCreature.Clips)
		local sleep: any = table.clone(FakeCreature.Clips.Sleep)
		sleep.Tracks = { Head = { 0, 0, 0, 0, 0, 0 } }
		clips.Sleep = sleep
		short.Clips = clips
		CreatureDrawings = require(BeastView.CreatureDrawings)
		CreatureDrawings.configure({
			creatures = { meadow_common = short },
			createMeshPart = function(meshId: string): BasePart
				local made = Instance.new("Part")
				made.Name = meshId
				return made
			end,
			warn = function(message: string)
				table.insert(warnings, message)
			end,
		})
		CreatureDrawings.load(function() end)
		task.wait()
		expect(CreatureDrawings.has("meadow_common")).toBe(false)
		expect((string.find(warnings[1], "Sleep", 1, true))).never.toBeNil()
	end)
end)

describe("CreatureDrawings textures", function()
	local BARE = { Body = "", Head = "", Eyes = "", FarSleep = "", FarStand = "" }

	it("leaves a creature without a texture untextured", function()
		bootBoth()
		expect(texturesOf("meadow_rare")).toEqual(BARE)
	end)

	it("keeps the stud texture of a creature that has one", function()
		bootBoth()
		-- The eyes glow: they are neon and wear no texture in either creature.
		expect(texturesOf("meadow_common")).toEqual({
			Body = STUDS,
			Head = STUDS,
			Eyes = "",
			FarSleep = STUDS,
			FarStand = STUDS,
		})
		expect(texturesOf("meadow_rare")).toEqual(BARE)
	end)
end)

describe("CreatureTemplates of a sleeping body", function()
	it("makes the sleeping body and its glow, the glow in neon at its level", function()
		creatures = { meadow_common = FakeSleeper }
		boot()
		local body = assert(templates().asleep, "expected a sleeping body")
		local glow = assert(templates().asleepGlow, "expected its glow")
		expect(body.Name).toBe("SleepBody")
		expect(body.Material).toBe(CreatureView.Material)
		expect((body :: MeshPart).TextureID).toBe(STUDS)
		expect(glow.Name).toBe("SleepGlow")
		expect(glow.Material).toBe(Enum.Material.Neon)
		expect(glow.Color.R).toBeCloseTo(0.5, 2)
		expect(glow.Color.G).toBeCloseTo(0.5, 2)
		expect(glow.Color.B).toBeCloseTo(0.5, 2)
		expect((glow :: MeshPart).TextureID).toBe("")
		for _, part in { body, glow } do
			expect(part.Anchored).toBe(true)
			expect(part.CanCollide or part.CanTouch or part.CanQuery).toBe(false)
		end
	end)
end)

describe("CreatureTemplates of a sleeping glow", function()
	it("glows no brighter than GlowMax, over which neon burns out", function()
		creatures = { meadow_common = sleeperWith("GlowLevel", 1) }
		boot()
		local glow = assert(templates().asleepGlow, "expected its glow")
		expect(glow.Color.R).toBeCloseTo(CreatureView.GlowMax, 2)
	end)

	it("draws a sleeping glow at level zero without neon, as any other piece", function()
		creatures = { meadow_common = sleeperWith("GlowLevel", 0) }
		boot()
		local glow = assert(templates().asleepGlow, "expected its glow")
		expect(glow.Material).toBe(CreatureView.Material)
		expect((glow :: MeshPart).TextureID).toBe(STUDS)
	end)

	it("makes no glow for a sleeping body that does not glow", function()
		creatures = { meadow_common = sleeperWith("GlowMeshId", "") }
		boot()
		expect(templates().asleep).never.toBeNil()
		expect(templates().asleepGlow).toBeNil()
	end)

	it("leaves a species whose sleeping glow mesh fails without templates, and says so", function()
		creatures = { meadow_common = FakeSleeper }
		failing = "mesh://SleepGlow"
		boot()
		expect(CreatureTemplates.has("meadow_common")).toBe(false)
		expect(ready).toEqual({})
		expect(#warnings).toBe(1)
		expect((string.find(warnings[1], "meadow_common", 1, true))).never.toBeNil()
	end)
end)

describe("CreatureTemplates of a creature that sleeps with its pieces", function()
	it("makes no sleeping body for a creature without one", function()
		boot()
		expect(templates().asleep).toBeNil()
		expect(templates().asleepGlow).toBeNil()
	end)
end)

-- Boots with meshes that come once `arrive` is called; returns those asked for until then.
local function bootSlow(those: { [string]: typeof(FakeCreature) }): ({ string }, () -> ())
	local asked: { string }, hasCome = {}, false
	CreatureDrawings = require(BeastView.CreatureDrawings)
	CreatureDrawings.configure({
		creatures = those,
		createMeshPart = function(meshId: string): BasePart
			table.insert(asked, meshId)
			while not hasCome do
				task.wait()
			end
			if meshId == failing then
				error("no such mesh")
			end
			return Instance.new("MeshPart")
		end,
		warn = function(message: string)
			table.insert(warnings, message)
		end,
	})
	CreatureDrawings.load(function(species: string)
		table.insert(ready, species)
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
