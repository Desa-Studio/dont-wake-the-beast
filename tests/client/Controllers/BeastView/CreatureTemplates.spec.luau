--!strict
-- Tests for the templates of the creatures that have a model of their own: when a species can
-- be drawn as its creature, when it is left to its blocks, and which of its parts wear a texture.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local FakeCreature = require(ReplicatedStorage.Tests.fakes.FakeCreature)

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
local creatures: { [string]: typeof(FakeCreature) }

local STUDS = FakeCreature.TextureId

local function boot(maxAnimated: number?)
	CreatureDrawings = require(BeastView.CreatureDrawings)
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
	local drawing = assert(CreatureDrawings.build("beast", species, false), "expected a drawing")
	local textures = {}
	for _, child in drawing:GetChildren() do
		if child:IsA("MeshPart") then
			textures[child.Name] = child.TextureID
		end
	end
	return textures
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
		expect(CreatureDrawings.build("beast", "swamp_common", true)).toBeNil()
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
