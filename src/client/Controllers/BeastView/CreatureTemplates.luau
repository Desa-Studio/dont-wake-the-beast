--!strict
-- CreatureTemplates: one template part per piece of every creature that has a model of its own,
-- and those of its sleeping body if it has one, made once from the meshes of Config/Creatures.
-- It clones them for CreatureDrawings too. Making a mesh part yields, so a species has no templates for a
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
	-- Where the eyes of each creature are, by species: without them it has no face but its mesh.
	read faces: { [string]: Creature.Face }?,
	-- Makes the part of a mesh; it yields. AssetService:CreateMeshPartAsync in the game.
	read createMeshPart: ((meshId: string) -> BasePart)?,
	-- Waits for the mesh of a part to be there to be seen, and says whether it came.
	read bringMesh: ((part: BasePart) -> boolean)?,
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
local SLEEP_BODY, SLEEP_GLOW, BUBBLE = "SleepBody", "SleepGlow", "Bubble"
local WHITE = Color3.new(1, 1, 1)

local CreatureTemplates = {}

local deps: Deps = {}
local templates: { [string]: Templates } = {}
-- From when each mesh is seen as soon as something shows it, and when something last did.
local shown: { [string]: { from: number, last: number } } = {}

-- A part that is only seen: anchored and out of the way of physics, touches and raycasts.
function CreatureTemplates.seenOnly(part: BasePart, name: string)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

-- A new snore bubble, hidden and without a parent.
function CreatureTemplates.bubble(): Part
	local bubble = Instance.new("Part")
	CreatureTemplates.seenOnly(bubble, BUBBLE)
	bubble.Shape = Enum.PartType.Ball
	bubble.Material = Enum.Material.SmoothPlastic
	bubble.Color = CreatureView.BubbleColor
	bubble.Reflectance = CreatureView.BubbleShine
	bubble.Transparency = 1
	return bubble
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

-- At level zero what glows does not glow in the game: it is drawn like any other piece. Over
-- GlowMax it would burn out, and is drawn at that.
local function glowAt(level: number): number?
	return if level > 0 then math.min(level, CreatureView.GlowMax) else nil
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

-- Tells the client's log, when there is one, that something is not drawn as it should.
function CreatureTemplates.warn(message: string)
	if deps.warn then
		deps.warn(message)
	end
end

-- The templates of `creature`, or what is wrong with its data or its meshes. It yields.
function CreatureTemplates.make(creature: Creature): (Templates?, string?)
	local problem = CreaturePose.problem(creature)
	if problem then
		return nil, problem
	end
	local ok, made: any = pcall(templatesOf, creature)
	if ok then
		return made, nil
	end
	return nil, tostring(made)
end

-- How long the engine still needs to show the mesh of `part`, which it has and which shows now.
local function untilSeen(part: BasePart): number
	-- One that is painted wears its mesh.
	local coat = part:FindFirstChildOfClass("SpecialMesh")
	local meshId = if coat
		then coat.MeshId
		elseif part:IsA("MeshPart") then part.MeshId
		else part.Name
	local now, seen = os.clock(), shown[meshId]
	if seen == nil or now - seen.last > CreatureView.SeenLastsSeconds then
		seen = { from = now + CreatureView.FirstSeenSeconds, last = now }
		shown[meshId] = seen
	end
	seen.last = now
	return math.max(seen.from - now, 0)
end

-- Calls `ready` once `part`, which shows from now on, is seen: now if it is already, and never if its mesh
-- does not come.
function CreatureTemplates.whenSeen(part: BasePart, ready: () -> ())
	local bring = deps.bringMesh
	if bring == nil then
		ready()
		return
	end
	task.spawn(function()
		local isDone, came = pcall(bring, part)
		if isDone and came then
			local left = untilSeen(part)
			if left > 0 then
				task.wait(left)
			end
			ready()
		else
			CreatureTemplates.warn(
				`CreatureTemplates: the mesh of a {part.Name} did not come: {came}`
			)
		end
	end)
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
			local made, problem = CreatureTemplates.make(creature)
			if made then
				templates[species] = made
				ready(species)
			else
				CreatureTemplates.warn(`CreatureDrawings: {species} keeps its blocks: {problem}`)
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

-- The pieces of `creature` cloned under `model` in `pose`, by name, and where each is at rest
-- from the creature's origin.
function CreatureTemplates.pieces(
	model: Model,
	creature: Creature,
	made: Templates,
	origin: CFrame,
	pose: CreaturePose.Pose
): ({ [string]: BasePart }, { [string]: CFrame })
	local pivots = {}
	for _, bone in creature.Bones do
		pivots[bone.Name] = bone.Pivot
	end
	local pieces, rest = {}, {}
	for _, piece in creature.Pieces do
		local part = made.pieces[piece.Name]:Clone()
		rest[piece.Name] = CFrame.new(pivots[piece.Name] + piece.Offset)
		part.CFrame = origin * pose[piece.Name] * rest[piece.Name]
		part.Parent = model
		pieces[piece.Name] = part
	end
	return pieces, rest
end

-- The two far meshes of `creature` under `model`.
function CreatureTemplates.farMeshes(
	model: Model,
	creature: Creature,
	made: Templates,
	origin: CFrame
): (BasePart, BasePart)
	local farSleep, farStand = made.farSleep:Clone(), made.farStand:Clone()
	farSleep.CFrame = origin * CFrame.new(creature.FarSleepOffset)
	farStand.CFrame = origin * CFrame.new(creature.FarStandOffset)
	farSleep.Parent, farStand.Parent = model, model
	return farSleep, farStand
end

-- Where the eyes of the creature `id` are and the colours round them, or nil for one without a face.
function CreatureTemplates.faceOf(id: string): Creature.Face?
	return if deps.faces then deps.faces[id] else nil
end

-- How many creatures may move at once.
function CreatureTemplates.maxAnimated(): number
	return deps.maxAnimated or CreatureView.MaxAnimated
end

return CreatureTemplates
