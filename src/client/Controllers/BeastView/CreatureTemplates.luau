--!strict
-- CreatureTemplates: one template part per piece of every creature that has a model of its own,
-- and those of its sleeping body if it has one, made once from the meshes of Config/Creatures.
-- It clones them for CreatureDrawings too. Making a mesh part yields, so a species has no templates for a
-- moment after the client starts, and never if one of its meshes does not come however many times it is asked
-- for: it is drawn with its blocks meanwhile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local MeshParts = require(ReplicatedStorage.Shared.Infra.MeshParts)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local CreatureOrder = require(script.Parent.CreatureOrder)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureQueue = require(script.Parent.CreatureQueue)
local Sight = require(script.Parent.Sight)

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
	-- For how long one creature may keep the others waiting: Config/CreatureView.HeldSeconds without it.
	read heldSeconds: number?,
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
-- What the species and the variants (CreatureVariants) go through, from the first one on.
local queue: CreatureQueue.Queue? = nil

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

-- Runs `jobs` at once, each in a thread of its own, and returns once all are over, with whether every one said
-- that it went well. It yields.
local function together(jobs: { () -> boolean }): boolean
	local left, isWhole = #jobs, true
	local over: Packages.Signal<> = Signal.new()
	for _, job in jobs do
		task.spawn(function()
			local isDone = job()
			isWhole = isWhole and isDone
			left -= 1
			if left == 0 then
				over:Fire()
			end
		end)
	end
	if left > 0 then
		over:Wait()
	end
	return isWhole
end

-- The templates of `creature`, or nil when one of its meshes never came. Each takes a trip to Roblox of some 0.4
-- seconds, and a creature has a dozen: they are asked for at once. One that fails is asked for again, and
-- `onFailure` hears of the first failure of each. It yields.
local function templatesOf(creature: Creature, onFailure: (failure: string) -> ()): Templates?
	-- Reason: every field is there when `together` says that it went well.
	local made: any = { pieces = {} }
	local jobs: { () -> boolean } = {}
	local function add(
		into: { [string]: BasePart },
		key: string,
		meshId: string,
		name: string,
		glow: number?
	)
		table.insert(jobs, function(): boolean
			local part = MeshParts.obtain(function(): BasePart
				return templateOf(creature, meshId, name, glow)
			end, onFailure)
			if part then
				into[key] = part
			end
			return part ~= nil
		end)
	end
	for _, piece in creature.Pieces do
		local glow = if piece.Glow then glowAt(piece.GlowLevel) else nil
		add(made.pieces, piece.Name, piece.MeshId, piece.Name, glow)
	end
	add(made, "farSleep", creature.FarSleepMeshId, FAR_SLEEP, nil)
	add(made, "farStand", creature.FarStandMeshId, FAR_STAND, nil)
	local lying = creature.Asleep
	if lying then
		add(made, "asleep", lying.MeshId, SLEEP_BODY, nil)
		if lying.GlowMeshId ~= "" then
			add(made, "asleepGlow", lying.GlowMeshId, SLEEP_GLOW, glowAt(lying.GlowLevel))
		end
	end
	return if together(jobs) then made else nil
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

-- Makes the templates of `creature` when its turn comes, before the others if it `isFirst`, and calls `done` with
-- them, or with nil if they cannot be had. The log hears once of what is wrong, `trouble` first. One that fails
-- gives its place to the next while it asks again.
function CreatureTemplates.make(
	creature: Creature,
	isFirst: boolean,
	trouble: string,
	done: (made: Templates?) -> ()
)
	local held = deps.heldSeconds or CreatureView.HeldSeconds
	local shared = queue or CreatureQueue.new(CreatureView.LoadedAtOnce, held)
	queue = shared
	shared.add(
		function(release: () -> ())
			local isTold = false
			local function tell(problem: string)
				if not isTold then
					isTold = true
					CreatureTemplates.warn(`{trouble}: {problem}`)
				end
				release()
			end
			local problem = CreaturePose.problem(creature)
			if problem then
				tell(problem)
				done(nil)
			else
				done(templatesOf(creature, tell))
			end
		end,
		isFirst,
		function()
			CreatureTemplates.warn(`{trouble}: some mesh of it did not answer in {held} seconds`)
		end
	)
end

-- Calls `ready` once `part` is seen (Sight): never if its mesh does not come or it is gone before.
function CreatureTemplates.whenSeen(part: BasePart, ready: () -> ())
	local bring = deps.bringMesh
	if bring == nil then
		ready()
		return
	end
	task.spawn(function()
		local isDone, came = pcall(bring, part)
		if isDone and came then
			if Sight.await(part) then
				ready()
			end
		else
			CreatureTemplates.warn(
				`CreatureTemplates: the mesh of a {part.Name} did not come: {came}`
			)
		end
	end)
end

-- Makes the templates of every creature, those the player meets first before the others (CreatureOrder), and calls
-- `ready` with a species once it can be drawn. A species whose mesh never comes is left to its blocks.
function CreatureTemplates.load(ready: (species: string) -> ())
	local creatures = deps.creatures
	if creatures == nil or deps.createMeshPart == nil then
		return
	end
	for _, species in CreatureOrder.of(creatures) do
		local trouble = `CreatureDrawings: {species} keeps its blocks for now`
		CreatureTemplates.make(creatures[species], false, trouble, function(made: Templates?)
			if made then
				templates[species] = made
				-- Out of this thread: the next one does not wait for it, and its errors are told as they are.
				task.spawn(ready, species)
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
