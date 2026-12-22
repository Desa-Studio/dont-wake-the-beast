--!strict
-- CreatureTemplates: one template part per piece of every creature that has a model of its own,
-- and those of its sleeping body if it has one, made once from the meshes of Config/Creatures.
-- CreatureDrawings clones them. Making a mesh part yields, so a species has no templates for a
-- moment after the client starts, and never if one of its meshes fails: it is drawn with its
-- blocks meanwhile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreaturePose = require(script.Parent.CreaturePose)

type Creature = Creature.Creature

-- What comes from outside. Without creatures or without a way to make their parts, nothing has
-- a drawing of its own.
export type Deps = {
	read creatures: { [string]: Creature }?,
	-- Makes the part of a mesh; it yields. AssetService:CreateMeshPartAsync in the game.
	read createMeshPart: ((meshId: string) -> BasePart)?,
	read maxAnimated: number?,
	read warn: ((message: string) -> ())?,
}

-- `asleep` is the sleeping body, for a creature that has one, and `asleepGlow` what glows on it.
export type Templates = {
	pieces: { [string]: BasePart },
	farSleep: BasePart,
	farStand: BasePart,
	asleep: BasePart?,
	asleepGlow: BasePart?,
}

local FAR_SLEEP, FAR_STAND = "FarSleep", "FarStand"
local SLEEP_BODY, SLEEP_GLOW = "SleepBody", "SleepGlow"
local WHITE = Color3.new(1, 1, 1)

local CreatureTemplates = {}

local deps: Deps = {}
local templates: { [string]: Templates } = {}

-- A part that is only seen: anchored and out of the way of physics, touches and raycasts.
function CreatureTemplates.seenOnly(part: BasePart, name: string)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

-- A glow piece is neon without a texture, which would put its glow out; its Color is a grey
-- that dims the colours of its mesh to its glow level. Any other piece wears the texture of its
-- creature, under which its own Color does nothing, or none when the creature comes without
-- one: it then shows the colours of its mesh (decisions D83, D103 and D108 of spec 002). `glow`
-- is the glow level of a glow piece, and nil for any other.
local function templateOf(creature: Creature, meshId: string, name: string, glow: number?): BasePart
	local make = assert(deps.createMeshPart, "CreatureDrawings: no way to make a mesh part")
	local part = make(meshId)
	CreatureTemplates.seenOnly(part, name)
	part.Color = WHITE
	if glow then
		part.Material = Enum.Material.Neon
		part.Color = Color3.new(glow, glow, glow)
	else
		part.Material = CreatureView.Material
		if creature.TextureId ~= "" and part:IsA("MeshPart") then
			part.TextureID = creature.TextureId
		end
	end
	return part
end

-- At level zero what glows does not glow in the game: it is drawn like any other piece.
local function glowAt(level: number): number?
	return if level > 0 then level else nil
end

local function templatesOf(creature: Creature): Templates
	local pieces = {}
	for _, piece in creature.Pieces do
		local glow = if piece.Glow then glowAt(piece.GlowLevel) else nil
		pieces[piece.Name] = templateOf(creature, piece.MeshId, piece.Name, glow)
	end
	local lying = creature.Asleep
	local asleep: BasePart?, asleepGlow: BasePart? = nil, nil
	if lying then
		asleep = templateOf(creature, lying.MeshId, SLEEP_BODY, nil)
		if lying.GlowMeshId ~= "" then
			asleepGlow = templateOf(creature, lying.GlowMeshId, SLEEP_GLOW, glowAt(lying.GlowLevel))
		end
	end
	return {
		pieces = pieces,
		farSleep = templateOf(creature, creature.FarSleepMeshId, FAR_SLEEP, nil),
		farStand = templateOf(creature, creature.FarStandMeshId, FAR_STAND, nil),
		asleep = asleep,
		asleepGlow = asleepGlow,
	}
end

-- Stores what comes from outside. A test passes doubles; BeastView passes the client's.
function CreatureTemplates.configure(given: Deps)
	deps = given
end

-- Makes the templates of every creature, each in its own thread because making a mesh part
-- yields, and calls `ready` with a species once it can be drawn. A species whose mesh fails is
-- left to its blocks.
function CreatureTemplates.load(ready: (species: string) -> ())
	if deps.creatures == nil or deps.createMeshPart == nil then
		return
	end
	for species, creature in deps.creatures do
		task.spawn(function()
			local problem = CreaturePose.problem(creature)
			local ok, made = false, nil :: any
			if problem == nil then
				ok, made = pcall(templatesOf, creature)
				problem = if ok then nil else tostring(made)
			end
			if ok then
				templates[species] = made
				ready(species)
			elseif deps.warn then
				deps.warn(`CreatureDrawings: {species} keeps its blocks: {problem}`)
			end
		end)
	end
end

-- Whether `species` can be drawn as its creature yet.
function CreatureTemplates.has(species: string?): boolean
	return species ~= nil and templates[species] ~= nil
end

-- The templates of `species` and its data, or nothing while it cannot be drawn.
function CreatureTemplates.of(species: string): (Templates?, Creature?)
	local made, creatures = templates[species], deps.creatures
	if made == nil or creatures == nil then
		return nil, nil
	end
	return made, creatures[species]
end

-- How many creatures may move at once.
function CreatureTemplates.maxAnimated(): number
	return deps.maxAnimated or CreatureView.MaxAnimated
end

return CreatureTemplates
