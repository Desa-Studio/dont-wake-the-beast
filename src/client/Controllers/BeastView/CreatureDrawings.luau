--!strict
-- CreatureDrawings: the local drawing of a beast whose species has a model of its own (spec 002).
-- It clones the template parts CreatureTemplates makes into a drawing, and moves the pieces of
-- the nearest drawings with their clip. A creature with a sleeping body shows it instead of the
-- pieces while it sleeps, and changes one for the other in a single frame (decision D123). Far
-- from the camera a drawing shows one mesh in a still pose instead. BeastView owns the drawings: it
-- builds them, places them with PivotTo and tells them which clip to play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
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
	bubble: BasePart,
	-- How far under the drawing's pivot the ground is.
	drop: number,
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
	-- The level and the clip its parts last showed, and whether its bubble did, so that they
	-- change only when it does.
	shownNear: boolean,
	shownClip: string,
	snoring: boolean,
}

local BUBBLE, ROOT = "Bubble", "Root"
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

local function show(part: BasePart, shown: boolean)
	part.Transparency = if shown then 0 else 1
end

-- Shows or hides the snore bubble of `drawing`: the engine is told only when that changes.
local function showBubble(drawing: Drawing, shown: boolean)
	if drawing.snoring ~= shown then
		drawing.snoring = shown
		show(drawing.bubble, shown)
	end
end

-- Shows the sleeping body of a near drawing that lies in it, the pieces of any other near one but
-- those its clip hides, or the one far mesh of a far one: asleep or standing.
local function showLevel(drawing: Drawing)
	if drawing.shownNear == drawing.near and drawing.shownClip == drawing.clip then
		return
	end
	drawing.shownNear, drawing.shownClip = drawing.near, drawing.clip
	local clip = drawing.creature.Clips[drawing.clip]
	local hidden = if clip then clip.Hidden else {}
	local lies = CreaturePose.lying(drawing.creature, drawing.clip) ~= nil
	for name, part in drawing.pieces do
		show(part, drawing.near and not lies and table.find(hidden, name) == nil)
	end
	if drawing.asleep then
		show(drawing.asleep, drawing.near and lies)
	end
	if drawing.asleepGlow then
		show(drawing.asleepGlow, drawing.near and lies)
	end
	local asleep = CreaturePose.asleep(drawing.clip)
	show(drawing.farSleep, not drawing.near and asleep)
	show(drawing.farStand, not drawing.near and not asleep)
	if not drawing.near or not asleep then
		showBubble(drawing, false)
		-- Its sleeping body is hidden: it is written on the first frame it shows again.
		drawing.writtenHeight = nil
	end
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

-- The pieces of `creature` cloned under `model` in `pose`, by name, and where each is at rest
-- from the creature's origin. Those of a creature with a sleeping body wait hidden under it.
local function piecesOf(
	model: Model,
	creature: Creature,
	made: CreatureTemplates.Templates,
	origin: CFrame,
	pose: CreaturePose.Pose
): ({ [string]: BasePart }, { [string]: CFrame })
	local pivots = {}
	for _, bone in creature.Bones do
		pivots[bone.Name] = bone.Pivot
	end
	local pieces, rest = {}, {}
	local hidden = if creature.Clips[SLEEP] then creature.Clips[SLEEP].Hidden else {}
	for _, piece in creature.Pieces do
		local part = made.pieces[piece.Name]:Clone()
		rest[piece.Name] = CFrame.new(pivots[piece.Name] + piece.Offset)
		part.CFrame = origin * pose[piece.Name] * rest[piece.Name]
		show(part, creature.Asleep == nil and table.find(hidden, piece.Name) == nil)
		part.Parent = model
		pieces[piece.Name] = part
	end
	return pieces, rest
end

-- The two far meshes and the snore bubble of `creature` under `model`, all hidden.
local function extrasOf(
	model: Model,
	creature: Creature,
	made: CreatureTemplates.Templates,
	origin: CFrame
): (BasePart, BasePart, BasePart)
	local farSleep, farStand = made.farSleep:Clone(), made.farStand:Clone()
	farSleep.CFrame = origin * CFrame.new(creature.FarSleepOffset)
	farStand.CFrame = origin * CFrame.new(creature.FarStandOffset)
	local bubble = Instance.new("Part")
	seenOnly(bubble, BUBBLE)
	bubble.Shape = Enum.PartType.Ball
	bubble.Material = Enum.Material.SmoothPlastic
	bubble.Color = CreatureView.BubbleColor
	bubble.CFrame = origin
	for _, extra in { farSleep, farStand, bubble } do
		show(extra, false)
		extra.Parent = model
	end
	return farSleep, farStand, bubble
end

-- A new drawing of a beast of `species` named `name`, without a parent and pivoted at the
-- middle of its body: the caller places it and owns it. nil when the species has no templates.
-- An `animated` one plays Sleep until told otherwise; the rest stay in their sleeping pose, or are
-- their sleeping body and nothing else.
-- `bodyHeight` is how tall the server's body of the beast is, when it is not the creature's own.
function CreatureDrawings.build(
	name: string,
	species: string,
	animated: boolean,
	bodyHeight: number?
): Model?
	local made, creature = CreatureTemplates.of(species)
	if made == nil or creature == nil then
		return nil
	end
	local model = emptyDrawing(name)
	local drop = (bodyHeight or creature.Body.Y) / 2
	local origin = originOf(model:GetPivot(), drop)
	local asleep, asleepGlow = CreatureSleeper.build(model, creature, made, origin)
	if asleep and not animated then
		return model
	end
	local pose = CreaturePose.sample(creature, if asleep then AWAKE else SLEEP, 0)
	local pieces, rest = piecesOf(model, creature, made, origin, pose)
	local farSleep, farStand, bubble = extrasOf(model, creature, made, origin)
	if animated then
		drawings[model] = {
			creature = creature,
			pieces = pieces,
			rest = rest,
			asleep = asleep,
			asleepGlow = asleepGlow,
			farSleep = farSleep,
			farStand = farStand,
			bubble = bubble,
			drop = drop,
			clip = SLEEP,
			after = nil,
			seconds = 0,
			pose = if asleep then nil else pose,
			from = nil,
			blendLeft = 0,
			near = true,
			pivot = model:GetPivot(),
			distance = 0,
			shownNear = true,
			shownClip = SLEEP,
			snoring = false,
		}
		model.Destroying:Once(function()
			drawings[model] = nil
		end)
	end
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

-- Has the drawing `model` play `clipName` from now on. A creature that was asleep wakes up first.
function CreatureDrawings.play(model: Model, clipName: string)
	local drawing = drawings[model]
	if drawing == nil or drawing.clip == clipName or drawing.after == clipName then
		return
	end
	local waking = CreaturePose.asleep(drawing.clip) and not CreaturePose.asleep(clipName)
	if waking and drawing.creature.Clips[AWAKE] then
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

-- Draws the snore bubble of `drawing` with `radius` over the snout, which is at `at` in the world;
-- without a place there is no bubble.
local function blow(drawing: Drawing, radius: number, at: Vector3?)
	showBubble(drawing, at ~= nil)
	if at then
		drawing.bubble.Size = Vector3.one * (2 * radius)
		send(drawing.bubble, CFrame.new(at + Vector3.new(0, CreatureView.BubbleLift * radius, 0)))
	end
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
	local origin = originOf(drawing.pivot, drawing.drop)
	local lying = CreaturePose.lying(creature, drawing.clip)
	if lying then
		blow(drawing, CreatureSleeper.breathe(drawing, lying, origin, send))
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
		send(part, origin * pose[name] * drawing.rest[name])
	end
	local snout = pose[creature.SnoutBone]
	local radius = if snout then CreaturePose.bubble(creature, drawing.clip, drawing.seconds) else 0
	blow(drawing, radius, if radius > 0 then origin * snout * creature.Snout else nil)
end

local function nearestFirst(a: Drawing, b: Drawing): boolean
	return a.distance < b.distance
end

-- The one loop of the module, every frame: picks each drawing's level by how far it is from
-- `camera`, and moves the nearest ones, all in one call to the engine.
function CreatureDrawings.step(seconds: number, camera: Vector3?)
	for model, drawing in drawings do
		local pivot = model:GetPivot()
		local distance = if camera then (camera - pivot.Position).Magnitude else 0
		drawing.pivot, drawing.distance = pivot, distance
		if distance > CreatureView.SwitchStuds + CreatureView.SwitchMargin then
			drawing.near = false
		elseif distance < CreatureView.SwitchStuds - CreatureView.SwitchMargin then
			drawing.near = true
		end
		if drawing.near then
			table.insert(nearby, drawing)
		else
			showLevel(drawing)
		end
	end
	local allowed = CreatureTemplates.maxAnimated()
	if #nearby > allowed then
		table.sort(nearby, nearestFirst)
	end
	for place, drawing in nearby do
		if place <= allowed then
			animate(drawing, seconds)
		end
		showLevel(drawing)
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
