--!strict
-- CreatureDrawings: the local drawing of a beast whose species has a model of its own (spec 002).
-- It clones the template parts CreatureTemplates makes into a drawing, and moves the pieces of
-- the nearest drawings with their clip. A creature with a sleeping body shows it instead of the
-- pieces while it sleeps, and changes one for the other in a single frame (decision D123). What
-- shows of each one, near and far, is CreatureLevels'. BeastView owns the drawings: it builds them,
-- places them with PivotTo and tells them which clip to play. The scale of a drawing is that of its
-- Model, whoever sets it: everything that moves in it follows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local CreatureLevels = require(script.Parent.CreatureLevels)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureSleeper = require(script.Parent.CreatureSleeper)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

type Creature = Creature.Creature

-- A drawing that moves. `rest` is where each piece is at rest, from the creature's origin.
type Drawing = {
	creature: Creature,
	pieces: { [string]: BasePart },
	rest: { [string]: CFrame },
	-- The body it sleeps in and what glows on it, for a creature that has them.
	asleep: BasePart?,
	asleepGlow: BasePart?,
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
	-- The pose its pieces were last seen in, to melt from; nil while its sleeping body hides them.
	pose: CreaturePose.Pose?,
	from: CreaturePose.Pose?,
	blendLeft: number,
	near: boolean,
	-- Where its pivot is and how far from the camera, as the step last saw them.
	pivot: CFrame,
	distance: number,
	-- Where its pivot was when what shows of it was last put in its place, and whether that was the
	-- near level: whoever moves a drawing may move its root alone.
	placed: CFrame?,
	placedNear: boolean,
	-- What CreatureLevels last showed of it.
	shownNear: boolean?,
	shownClip: string?,
}

-- The data of a creature and the templates of its parts.
type Source = { creature: Creature, made: CreatureTemplates.Templates }

local ROOT = "Root"
local SLEEP, AWAKE = "Sleep", "Awake"

local CreatureDrawings = {}

local drawings: { [Model]: Drawing } = {}
local seenOnly = CreatureTemplates.seenOnly
-- The near drawings of a frame, and what moves in it and where to: the step fills them again
-- every frame.
local nearby: { Drawing } = {}
local parts: { BasePart }, places: { CFrame } = {}, {}

-- Templates are CreatureTemplates' to make and to know; peers of BeastView ask here.
CreatureDrawings.configure = CreatureTemplates.configure
CreatureDrawings.load = CreatureTemplates.load
CreatureDrawings.has = CreatureTemplates.has

-- Where the creature's origin is, on the ground: `pivot`, that of its drawing, is the middle of
-- the server's body, `drop` studs over it.
local function originOf(pivot: CFrame, drop: number): CFrame
	return pivot * CFrame.new(0, -drop, 0)
end

-- An empty drawing named `name`, whose pivot is that of a part nobody sees.
local function emptyDrawing(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	seenOnly(root, ROOT)
	root.Size = Vector3.one
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root
	return model
end

-- Everything of `source` under `model`, at scale 1, about to play `clip` over ground `drop` studs
-- under the pivot.
local function drawingOf(model: Model, source: Source, clip: string, drop: number): Drawing
	local creature, made = source.creature, source.made
	local origin = originOf(model:GetPivot(), drop)
	local asleep, asleepGlow = CreatureSleeper.build(model, creature, made, origin)
	local lies = CreaturePose.lying(creature, clip) ~= nil
	local pose = CreaturePose.sample(creature, if lies then AWAKE else clip, 0)
	local pieces, rest = CreatureTemplates.pieces(model, creature, made, origin, pose)
	local farSleep, farStand = CreatureTemplates.farMeshes(model, creature, made, origin)
	return {
		creature = creature,
		pieces = pieces,
		rest = rest,
		asleep = asleep,
		asleepGlow = asleepGlow,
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
		pose = if lies then nil else pose,
		from = nil,
		blendLeft = 0,
		near = true,
		pivot = model:GetPivot(),
		distance = 0,
		placed = nil,
		placedNear = true,
		shownNear = nil,
		shownClip = nil,
	}
end

-- A new drawing of the beast `spec` says, without a parent and pivoted at the middle of its body:
-- the caller places it and owns it. nil when its species has no templates. With a clip it plays it
-- from the start; without one it stays in its sleeping pose, or is its sleeping body and nothing
-- else. `bodyHeight` is how tall the server's body of the beast is, when there is one.
function CreatureDrawings.build(spec: ClientContext.DrawingSpec, bodyHeight: number?): Model?
	local made, creature = CreatureTemplates.of(spec.species or "")
	if made == nil or creature == nil then
		return nil
	end
	local model, clip = emptyDrawing(spec.name), spec.clip
	-- The ground is under the middle of the body, which is as many times bigger as the drawing.
	local scale = CreatureLevels.scaleOf(spec.size)
	local drop = (if bodyHeight then bodyHeight / scale else CreatureView.BodyHeight) / 2
	if clip == nil and creature.Asleep then
		CreatureSleeper.build(model, creature, made, originOf(model:GetPivot(), drop))
	else
		local source = { creature = creature, made = made }
		local drawing = drawingOf(model, source, clip or SLEEP, drop)
		CreatureLevels.show(drawing)
		if clip then
			drawings[model] = drawing
			model.Destroying:Once(function()
				drawings[model] = nil
			end)
		end
	end
	CreatureLevels.finish(model, spec.size)
	return model
end

-- Has `drawing` play `clip` from its start, and `after` once that is over. Its pieces melt into it
-- from the pose they were seen in; to and from its sleeping body, what shows changes in one frame.
local function change(drawing: Drawing, clip: string, after: string?)
	drawing.clip, drawing.after, drawing.seconds = clip, after, 0
	if CreaturePose.lying(drawing.creature, clip) then
		drawing.pose = nil
	end
	drawing.from = drawing.pose
	drawing.blendLeft = if drawing.from then CreatureView.BlendSeconds else 0
end

-- Has the drawing `model` play `clipName` from now on. A creature that was asleep wakes up first,
-- unless waking up is what it is asked for.
function CreatureDrawings.play(model: Model, clipName: string)
	local drawing = drawings[model]
	if drawing == nil or drawing.clip == clipName or drawing.after == clipName then
		return
	end
	local waking = CreaturePose.asleep(drawing.clip) and not CreaturePose.asleep(clipName)
	if waking and clipName ~= AWAKE and drawing.creature.Clips[AWAKE] then
		change(drawing, AWAKE, clipName)
	else
		change(drawing, clipName, nil)
	end
end

-- The clip the drawing `model` plays, or nil when it is not one that moves.
function CreatureDrawings.clipOf(model: Model): string?
	local drawing = drawings[model]
	return if drawing then drawing.clip else nil
end

-- The box of the creature of the drawing `model` standing, at the scale it has now, whatever it shows;
-- nil when it is not one that moves.
function CreatureDrawings.standingBox(model: Model): ClientContext.Box?
	local drawing = drawings[model]
	if drawing == nil then
		return nil
	end
	local creature, scale = drawing.creature, model:GetScale()
	local middle = creature.FarStandOffset - Vector3.new(0, drawing.drop, 0)
	local half = creature.FarStandSize / 2
	return { low = (middle - half) * scale, high = (middle + half) * scale }
end

-- Whether there is any drawing to move: without one, a frame costs nothing here.
function CreatureDrawings.any(): boolean
	return next(drawings) ~= nil
end

-- Stops moving the drawing `model`. Destroying it does the same.
function CreatureDrawings.release(model: Model)
	drawings[model] = nil
end

-- Has `part` go to `place` at the end of the step, with everything else that moves.
local function send(part: BasePart, place: CFrame)
	table.insert(parts, part)
	table.insert(places, place)
end

-- `place`, from a creature's origin, for a creature `scale` times as big.
local function scaled(place: CFrame, scale: number): CFrame
	return if scale == 1 then place else place.Rotation + place.Position * scale
end

-- Moves `drawing` on by `seconds`: its sleeping body while it lies in it, with its pieces hidden
-- where they are, or else its pieces.
local function animate(drawing: Drawing, seconds: number)
	local creature = drawing.creature
	drawing.seconds += seconds
	local clip = creature.Clips[drawing.clip]
	if clip and not clip.Loop and drawing.after and drawing.seconds >= clip.Seconds then
		change(drawing, drawing.after, nil)
	end
	local scale = drawing.scale
	local origin = originOf(drawing.pivot, drawing.drop * scale)
	local lying = CreaturePose.lying(creature, drawing.clip)
	if lying then
		local blown, snoutAt = CreatureSleeper.breathe(drawing, lying, origin, send)
		CreatureLevels.blow(drawing.bubble, blown, snoutAt, send)
		return
	end
	local pose = CreaturePose.sample(creature, drawing.clip, drawing.seconds)
	if drawing.from and drawing.blendLeft > 0 then
		local share = 1 - drawing.blendLeft / CreatureView.BlendSeconds
		pose = CreaturePose.blend(drawing.from, pose, share)
		drawing.blendLeft -= seconds
	end
	drawing.pose = pose

	for name, part in drawing.pieces do
		send(part, origin * scaled(pose[name] * drawing.rest[name], scale))
	end
	local snout = pose[creature.SnoutBone]
	local radius = if snout then CreaturePose.bubble(creature, drawing.clip, drawing.seconds) else 0
	local at = if radius > 0 then origin * (snout * creature.Snout * scale) else nil
	CreatureLevels.blow(drawing.bubble, radius * scale, at, send)
end

-- Has what shows of `drawing`, which is not animated this frame, follow its pivot if that moved: its
-- far meshes, or its pieces in the pose they hold.
local function follow(drawing: Drawing)
	if drawing.placed == drawing.pivot and drawing.placedNear == drawing.near then
		return
	end
	if drawing.near then
		animate(drawing, 0)
	else
		local creature, scale = drawing.creature, drawing.scale
		local origin = originOf(drawing.pivot, drawing.drop * scale)
		send(drawing.farSleep, origin * CFrame.new(creature.FarSleepOffset * scale))
		send(drawing.farStand, origin * CFrame.new(creature.FarStandOffset * scale))
	end
	drawing.placed, drawing.placedNear = drawing.pivot, drawing.near
end

-- The one loop of the module, every frame: picks each drawing's level by how far it is from
-- `camera`, and moves the nearest ones, all in one call to the engine.
function CreatureDrawings.step(seconds: number, camera: Vector3?)
	for model, drawing in drawings do
		local pivot = model:GetPivot()
		local distance = if camera then (camera - pivot.Position).Magnitude else 0
		drawing.pivot, drawing.distance, drawing.scale = pivot, distance, model:GetScale()
		drawing.near = CreatureLevels.isNear(drawing.near, distance)
		if drawing.near then
			table.insert(nearby, drawing)
		else
			follow(drawing)
			CreatureLevels.show(drawing)
		end
	end
	local moving = CreatureLevels.moving(nearby)
	for place, drawing in nearby do
		if place <= moving then
			animate(drawing, seconds)
			drawing.placed, drawing.placedNear = drawing.pivot, true
		else
			follow(drawing)
			-- It stops where it is, but no bubble stays on the snout of one that does not breathe.
			CreatureLevels.burst(drawing.bubble)
		end
		CreatureLevels.show(drawing)
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- Emptied now, not at the next step: they would keep what is destroyed meanwhile.
	table.clear(nearby)
	table.clear(parts)
	table.clear(places)
end

return CreatureDrawings
