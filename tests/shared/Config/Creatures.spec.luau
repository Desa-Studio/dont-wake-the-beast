--!strict
-- Tests for Config/Creatures: every species has a creature of its own, and every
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

-- Every mesh `creature` is drawn with, by the part it draws. One that sleeps with its pieces has no
-- sleeping body.
local function meshesOf(creature: Creature.Creature | Creature.Variant): { [string]: string }
	local ids: { [string]: string } = {
		FarSleep = creature.FarSleepMeshId,
		FarStand = creature.FarStandMeshId,
	}
	for _, piece in creature.Pieces do
		ids[piece.Name] = piece.MeshId
	end
	local lying = creature.Asleep
	if lying then
		ids.SleepBody = lying.MeshId
		if lying.GlowMeshId ~= "" then
			ids.SleepGlow = lying.GlowMeshId
		end
	end
	return ids
end

describe("Creatures", function()
	it("has a creature for every species, under its own id", function()
		for _, species in ValidateWorld.allSpecies() do
			local creature = Creatures[species.id]
			expect({ species.id, creature and creature.Id }).toEqual({ species.id, species.id })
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

	it("puts out the throats of the Hushhydra while it sleeps, and only then", function()
		local hydra = Creatures.swamp_legendary
		local lying = assert(hydra.Asleep, "it has no sleeping body")
		expect(lying.GlowMeshId).never.toBe("")
		expect(lying.GlowLevel).toBe(0)
		local lit = 0
		for _, piece in hydra.Pieces do
			if string.find(piece.Name, "^Throat") then
				lit += if piece.Glow and piece.GlowLevel > 0 then 1 else 0
			end
		end
		expect(lit).toBe(3)
	end)
end)

describe("Creatures, mutated", function()
	it("has every mutation of every creature but the Legendary", function()
		for _, species in ValidateWorld.allSpecies() do
			local variants = Creatures[species.id].Variants
			for name in Mutations do
				local isThere = variants ~= nil and variants[name] ~= nil
				expect({ species.id, name, isThere }).toEqual({
					species.id,
					name,
					species.rarity ~= "Legendary",
				})
			end
		end
	end)

	it("draws no part with the mesh of another, of any creature or mutation", function()
		local owners: { [string]: string } = {}
		for id, creature in Creatures do
			for part, mesh in meshesOf(creature) do
				owners[mesh] = `{id}.{part}`
			end
		end
		for id, creature in Creatures do
			for name, variant in creature.Variants or {} do
				for part, mesh in meshesOf(variant) do
					local whose = `{id}.{name}.{part}`
					expect({ whose, string.match(mesh, "^rbxassetid://%d+$") }).toEqual({
						whose,
						mesh,
					})
					-- A Golden keeps some piece of its creature, as its eyes, and Roblox gives one id to
					-- the same mesh.
					local owner = owners[mesh]
					local isKept = name == "Golden" and owner == `{id}.{part}`
					expect({ whose, if isKept then nil else owner }).toEqual({ whose })
					owners[mesh] = whose
				end
			end
		end
	end)
end)
