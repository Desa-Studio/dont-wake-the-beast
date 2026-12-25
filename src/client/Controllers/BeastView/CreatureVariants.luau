--!strict
-- CreatureVariants: what a beast with a mutation is drawn from. A creature may come with a variant for
-- a mutation (Types/Creature), with meshes and a sleeping body of its own. The templates of a variant
-- are made when the first beast of it is drawn, which takes a moment; meanwhile, and for good without
-- a variant or when one of its meshes fails, the beast is drawn from its base painted all over in
-- the mutation's accent (Config/BeastLook). What glows keeps its colours in that paint.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

type Creature = Creature.Creature
type Templates = CreatureTemplates.Templates

-- The data of a creature and the templates of its parts. `awaits` is the variant that will take its
-- place once its meshes arrive, when there is one on its way.
export type Source = { creature: Creature, made: Templates, awaits: string? }

local CreatureVariants = {}

-- The variants whose templates are made, by key; `false` is one that failed.
local finished: { [string]: Source | false } = {}
local asked: { [string]: boolean } = {}
-- The painted templates of the bases, by key.
local painted: { [string]: Templates } = {}
local arrived: ((key: string, source: Source?) -> ())? = nil

-- A part that draws the mesh of `part` in `color` alone. A mesh part cannot: its Color only darkens
-- the colours of its vertices, and a dark beast would never look golden. A SpecialMesh does not have
-- them (seen in the game). What glows is left as it is.
local function coated(part: BasePart, meshId: string, color: Color3): BasePart
	if part.Material == Enum.Material.Neon then
		return part
	end
	local made = Instance.new("Part")
	CreatureTemplates.seenOnly(made, part.Name)
	made.Size = part.Size
	made.Material = part.Material
	made.Color = color
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = meshId
	mesh.Parent = made
	return made
end

-- The templates `made` of `creature`, painted in `color`.
local function paint(creature: Creature, made: Templates, color: Color3): Templates
	local pieces = {}
	for _, piece in creature.Pieces do
		pieces[piece.Name] = coated(made.pieces[piece.Name], piece.MeshId, color)
	end
	local lying = creature.Asleep
	return {
		pieces = pieces,
		farSleep = coated(made.farSleep, creature.FarSleepMeshId, color),
		farStand = coated(made.farStand, creature.FarStandMeshId, color),
		asleep = if made.asleep and lying
			then coated(made.asleep, lying.MeshId, color)
			else made.asleep,
		asleepGlow = if made.asleepGlow and lying
			then coated(made.asleepGlow, lying.GlowMeshId, color)
			else made.asleepGlow,
	}
end

-- The data of `creature` drawn in `mutation` with the meshes it has already, by key.
local named: { [string]: Creature } = {}

local function nameOf(key: string, creature: Creature, mutation: string): Creature
	local known = named[key]
	if known == nil then
		-- Reason: a creature is read only by type; the copy says one thing more.
		local copy: any = table.clone(creature)
		copy.Mutation = mutation
		known = table.freeze(copy) :: Creature
		named[key] = known
	end
	return known
end

-- `creature` as its variant: everything the variant does not say is the base's, its bones and its
-- clips above all.
local function dressed(creature: Creature, mutation: string, variant: Creature.Variant): Creature
	return {
		Id = creature.Id,
		Mutation = mutation,
		Body = creature.Body,
		TextureId = "",
		FarSleepMeshId = variant.FarSleepMeshId,
		FarSleepOffset = variant.FarSleepOffset,
		FarSleepSize = variant.FarSleepSize,
		FarStandMeshId = variant.FarStandMeshId,
		FarStandOffset = variant.FarStandOffset,
		FarStandSize = variant.FarStandSize,
		SnoutBone = creature.SnoutBone,
		Snout = creature.Snout,
		Bones = creature.Bones,
		Pieces = variant.Pieces,
		Clips = creature.Clips,
		Asleep = variant.Asleep,
	}
end

-- Makes the templates of the variant `key`, in a thread of its own because making a mesh part yields.
local function ask(key: string, creature: Creature)
	asked[key] = true
	task.spawn(function()
		local made, problem = CreatureTemplates.make(creature)
		local source: Source? = if made then { creature = creature, made = made } else nil
		finished[key] = source or false
		if problem then
			CreatureTemplates.warn(`CreatureVariants: {key} is drawn as its base: {problem}`)
		end
		if arrived then
			arrived(key, source)
		end
	end)
end

-- Has `listener` told of every variant that arrives, with what to draw it from, or that fails.
function CreatureVariants.listen(listener: (key: string, source: Source?) -> ())
	arrived = listener
end

-- What a beast of `species` with `mutation` is drawn from now, or nil while its species cannot be
-- drawn as its creature.
function CreatureVariants.of(species: string, mutation: string?): Source?
	local made, creature = CreatureTemplates.of(species)
	if made == nil or creature == nil then
		return nil
	elseif mutation == nil then
		return { creature = creature, made = made }
	end
	local key = `{species}/{mutation}`
	local variant = if creature.Variants then creature.Variants[mutation] else nil
	if variant and not asked[key] then
		ask(key, dressed(creature, mutation, variant))
	end
	local ready = finished[key]
	if ready then
		return ready
	end
	local look = BeastLook.Mutations[mutation]
	if look and painted[key] == nil then
		painted[key] = paint(creature, made, look.Accent)
	end
	return {
		creature = nameOf(key, creature, mutation),
		made = painted[key] or made,
		awaits = if variant and ready == nil then key else nil,
	}
end

return CreatureVariants
