--!strict
-- Tests for Config/Creatures: the four species of the Meadow have a creature of their own, and every
-- mesh the registry names is one of Roblox, used once (R002-T025), without a texture (R002-T045), and
-- the mutations of each are its own (R002-T021).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local ValidateWorld = require(ReplicatedStorage.Shared.Config.ValidateWorld)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Every mesh `creature` is drawn with. One that sleeps with its pieces has no sleeping body.
local function meshesOf(creature: Creature.Creature | Creature.Variant): { string }
	local ids = { creature.FarSleepMeshId, creature.FarStandMeshId }
	for _, piece in creature.Pieces do
		table.insert(ids, piece.MeshId)
	end
	local lying = creature.Asleep
	if lying then
		table.insert(ids, lying.MeshId)
		if lying.GlowMeshId ~= "" then
			table.insert(ids, lying.GlowMeshId)
		end
	end
	return ids
end

describe("Creatures", function()
	it("has a creature for every species of the Meadow, under its own id", function()
		for _, species in ValidateWorld.allSpecies() do
			if species.biome == "Meadow" and species.rarity ~= "Legendary" then
				local creature = Creatures[species.id]
				expect({ species.id, creature and creature.Id }).toEqual({ species.id, species.id })
			end
		end
	end)

	it("names a mesh of Roblox for every part, and none twice", function()
		local owners: { [string]: string } = {}
		for id, creature in Creatures do
			for _, mesh in meshesOf(creature) do
				expect({ id, string.match(mesh, "^rbxassetid://%d+$") }).toEqual({ id, mesh })
				expect({ id, mesh, owners[mesh] }).toEqual({ id, mesh })
				owners[mesh] = id
			end
		end
	end)

	it("draws none with the texture of the voxel style, and each asleep in its own body", function()
		for id, creature in Creatures do
			local texture, isLying = creature.TextureId, creature.Asleep ~= nil
			expect({ id, texture, isLying }).toEqual({ id, "", true })
		end
	end)

	it("lays the Thundernap asleep on the ground, in its own body, with its veins lit", function()
		local lying = assert(Creatures.meadow_epic.Asleep, "it has no sleeping body")
		expect(math.abs(lying.Offset.Y - lying.Size.Y / 2) < 0.01).toBe(true)
		expect(lying.GlowMeshId).never.toBe("")
		expect(lying.GlowLevel > 0).toBe(true)
	end)
end)

describe("Creatures, mutated", function()
	it("has every mutation of every creature, in meshes of its own", function()
		for id, creature in Creatures do
			for name in Mutations do
				local variant =
					assert(creature.Variants and creature.Variants[name], `{id} has no {name}`)
				local owners = {}
				for _, mesh in meshesOf(creature) do
					owners[mesh] = true
				end
				local shared = 0
				for _, mesh in meshesOf(variant) do
					expect({ id, string.match(mesh, "^rbxassetid://%d+$") }).toEqual({ id, mesh })
					shared += if owners[mesh] then 1 else 0
				end
				-- A Golden keeps the eyes of its creature, and Roblox gives one id to the same mesh.
				expect({ id, name, shared }).toEqual({ id, name, if name == "Golden" then 1 else 0 })
			end
		end
	end)
end)
