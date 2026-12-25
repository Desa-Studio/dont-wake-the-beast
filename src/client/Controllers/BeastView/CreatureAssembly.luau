--!strict
-- CreatureAssembly: puts together the parts of the drawing of a creature, cloned from its templates, and
-- what CreatureDrawings has to know of it to move it. It moves nothing itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreatureLevels = require(script.Parent.CreatureLevels)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureSleeper = require(script.Parent.CreatureSleeper)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local CreatureVariants = require(script.Parent.CreatureVariants)
local Expressions = require(script.Parent.Expressions)

-- A drawing that moves. `rest` is where each piece is at rest, from the creature's origin.
export type Drawing = {
	read model: Model,
	creature: Creature.Creature,
	pieces: { [string]: BasePart },
	rest: { [string]: CFrame },
	-- The body it sleeps in and what glows on it, for a creature that has them, and the mesh of that
	-- body when it is painted.
	asleep: BasePart?,
	asleepGlow: BasePart?,
	asleepCoat: SpecialMesh?,
	-- The height that body was last written with, and where the creature's origin was then; no
	-- height when it has not been written since it was built or last hidden.
	writtenHeight: number?,
	writtenOrigin: CFrame?,
	farSleep: BasePart,
	farStand: BasePart,
	bubble: CreatureLevels.Bubble,
	-- How far under the drawing's pivot the ground is at scale 1, and the scale of its Model, as
	-- the step last saw it.
	drop: number,
	scale: number,
	clip: string,
	-- The clip to play once the one that plays once is over.
	after: string?,
	seconds: number,
	-- How many times faster than it was made its clip goes.
	pace: number,
	-- The pose its pieces were last seen in, to melt from; nil while its sleeping body hides them.
	pose: CreaturePose.Pose?,
	from: CreaturePose.Pose?,
	blendLeft: number,
	-- The clip whose pose it was last seen whole in; nil while it melts into another one.
	settled: string?,
	near: boolean,
	-- For one some way off, which moves in one of every two frames: whether it is of the half that skips
	-- first, and whether it moved in the last frame, so that it may skip this one.
	odd: boolean,
	rested: boolean,
	-- Where its pivot is and how far from the camera, as the step last saw them.
	pivot: CFrame,
	distance: number,
	-- How far into its breath it falls asleep, and when its snore has to be written while it is far
	-- (FarSnore).
	phase: number,
	due: number,
	-- Where its pivot was when what shows of it was last put in its place, and whether that was the
	-- near level: whoever moves a drawing may move its root alone.
	placed: CFrame?,
	placedNear: boolean,
	-- What CreatureLevels last showed of it.
	shownNear: boolean?,
	shownClip: string?,
}

local ROOT = "Root"
local SLEEP, AWAKE = "Sleep", "Awake"

local CreatureAssembly = {}

-- Where the creature's origin is, on the ground: `pivot`, that of its drawing, is the middle of
-- the server's body, `drop` studs over it.
function CreatureAssembly.originOf(pivot: CFrame, drop: number): CFrame
	return pivot * CFrame.new(0, -drop, 0)
end

-- An empty drawing named `name`, whose pivot is that of a part nobody sees.
function CreatureAssembly.empty(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	CreatureTemplates.seenOnly(root, ROOT)
	root.Size = Vector3.one
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root
	return model
end

-- Everything of `source` under `model`, at scale 1, about to play `clip` over ground `drop` studs
-- under the pivot.
local function whole(
	model: Model,
	source: CreatureVariants.Source,
	clip: string,
	drop: number
): Drawing
	local creature, made = source.creature, source.made
	local origin = CreatureAssembly.originOf(model:GetPivot(), drop)
	local asleep, asleepGlow = CreatureSleeper.build(model, creature, made, origin)
	local lies = CreaturePose.lying(creature, clip) ~= nil
	local pose = CreaturePose.sample(creature, if lies then AWAKE else clip, 0)
	local pieces, rest = CreatureTemplates.pieces(model, creature, made, origin, pose)
	local farSleep, farStand = CreatureTemplates.farMeshes(model, creature, made, origin)
	return {
		model = model,
		creature = creature,
		pieces = pieces,
		rest = rest,
		asleep = asleep,
		asleepGlow = asleepGlow,
		asleepCoat = if asleep then asleep:FindFirstChildOfClass("SpecialMesh") else nil,
		writtenHeight = nil,
		writtenOrigin = nil,
		farSleep = farSleep,
		farStand = farStand,
		bubble = CreatureLevels.newBubble(model),
		drop = drop,
		scale = 1,
		clip = clip,
		after = nil,
		seconds = 0,
		pace = 1,
		pose = if lies then nil else pose,
		from = nil,
		blendLeft = 0,
		settled = nil,
		near = true,
		odd = false,
		rested = false,
		pivot = model:GetPivot(),
		distance = 0,
		phase = 0,
		due = 0,
		placed = nil,
		placedNear = true,
		shownNear = nil,
		shownClip = nil,
	}
end

-- Fills `model`, which is at scale 1, with what `source` draws. With a clip it gives the drawing that
-- plays it; without one it stays in its sleeping pose, or is its sleeping body and nothing else.
function CreatureAssembly.fill(
	model: Model,
	source: CreatureVariants.Source,
	clip: string?,
	drop: number
): Drawing?
	if clip == nil and source.creature.Asleep then
		local origin = CreatureAssembly.originOf(model:GetPivot(), drop)
		local body = CreatureSleeper.build(model, source.creature, source.made, origin)
		if body then
			-- Nobody moves it: its face is put now, and not when it comes near.
			Expressions.shut(model, source.creature, body)
		end
		return nil
	end
	local drawing = whole(model, source, clip or SLEEP, drop)
	CreatureLevels.show(drawing)
	return if clip then drawing else nil
end

return CreatureAssembly
