--!strict
-- CreatureDrawings: the local drawing of a beast whose species has a model of its own (spec 002).
-- CreatureAssembly puts one together from template parts, those of its mutation when it has one
-- (CreatureVariants), and this moves the pieces of the nearest drawings with their clip. A creature
-- with a sleeping body shows it instead of the pieces while it sleeps, and changes one for the other
-- in a single frame (decision D123). What shows of each one, near and far, is CreatureLevels'.
-- BeastView owns the drawings: it builds them, places them with PivotTo and tells them which clip to
-- play. The scale of a drawing is that of its Model, whoever sets it: everything that moves in it
-- follows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local BeastViewTypes = require(ReplicatedStorage.Shared.Types.BeastView)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local CreatureArrivals = require(script.Parent.CreatureArrivals)
local CreatureAssembly = require(script.Parent.CreatureAssembly)
local CreatureLevels = require(script.Parent.CreatureLevels)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureSleeper = require(script.Parent.CreatureSleeper)
local CreatureTemplates = require(script.Parent.CreatureTemplates)
local CreatureVariants = require(script.Parent.CreatureVariants)
local Expressions = require(script.Parent.Expressions)
local FarSnore = require(script.Parent.FarSnore)

type Drawing = CreatureAssembly.Drawing

local AWAKE = "Awake"

local CreatureDrawings = {}

local drawings: { [Model]: Drawing } = {}
local onDressed: ((model: Model) -> ())? = nil
local originOf = CreatureAssembly.originOf
-- The near drawings of a frame, and what moves in it and where to: the step fills them again
-- every frame.
local nearby: { Drawing } = {}
local parts: { BasePart }, places: { CFrame } = {}, {}
-- How many drawings were built: half of them skip the frames the other half moves in.
local built = 0
-- The seconds they have been moving for: when each far one snores goes by them.
local clock = 0

-- Templates are CreatureTemplates' to make and to know; peers of BeastView ask here.
CreatureDrawings.configure = CreatureTemplates.configure
CreatureDrawings.has = CreatureTemplates.has

-- Changes what a drawing is made of for what its variant draws, where it is, at its scale and going on
-- with the clip it plays: whoever holds it has nothing to do but to look at its new size.
local function dress(due: CreatureArrivals.Due)
	local model = due.model
	local scale, old = model:GetScale(), drawings[model]
	for _, part in due.parts do
		part:Destroy()
	end
	model:ScaleTo(1)
	local new = CreatureAssembly.fill(model, due.source, if old then old.clip else nil, due.drop)
	if old and new then
		new.after, new.seconds, new.near = old.after, old.seconds, old.near
		new.pace = old.pace
		new.odd, new.rested, new.phase = old.odd, old.rested, old.phase
		new.pose, new.from, new.blendLeft = old.pose, old.from, old.blendLeft
		drawings[model] = new
	end
	CreatureLevels.follow(model)
	model:ScaleTo(scale)
end

-- Changes the drawings whose variant arrived, a few a frame.
local function dressSome(camera: Vector3?)
	local tell = onDressed
	for _, due in CreatureArrivals.take(camera, CreatureView.DressedPerFrame) do
		dress(due)
		if tell then
			tell(due.model)
		end
	end
end

-- Makes the templates of every creature: `ready` is told of each species that can be drawn from then
-- on, and `dressed` of each drawing that has just changed into its variant.
function CreatureDrawings.load(ready: (species: string) -> (), dressed: ((model: Model) -> ())?)
	onDressed = dressed
	CreatureVariants.listen(CreatureArrivals.arrive)
	CreatureTemplates.load(ready)
end

-- A new drawing of the beast `spec` says, without a parent and pivoted at the middle of its body:
-- the caller places it and owns it. nil when its species has no templates. With a clip it plays it
-- from the start; without one it stays in its sleeping pose, or is its sleeping body and nothing
-- else. `bodyHeight` is how tall the server's body of the beast is, when there is one.
function CreatureDrawings.build(spec: ClientContext.DrawingSpec, bodyHeight: number?): Model?
	local source = CreatureVariants.of(spec.species or "", spec.mutation)
	if source == nil then
		return nil
	end
	local model = CreatureAssembly.empty(spec.name)
	-- The ground is under the middle of the body, which is as many times bigger as the drawing.
	local scale = CreatureLevels.scaleOf(spec.size)
	local drop = (if bodyHeight then bodyHeight / scale else CreatureView.BodyHeight) / 2
	local drawing = CreatureAssembly.fill(model, source, spec.clip, drop)
	if drawing then
		drawing.phase = FarSnore.phaseOf(built)
		if CreaturePose.lying(drawing.creature, drawing.clip) then
			drawing.seconds = drawing.phase
		end
		built += 1
		drawing.odd = built % 2 == 1
		drawing.rested = not drawing.odd
		drawings[model] = drawing
		model.Destroying:Once(function()
			drawings[model] = nil
		end)
	end
	if source.awaits then
		CreatureArrivals.await(model, source.awaits, drop)
	end
	CreatureLevels.finish(model, spec.size)
	return model
end

-- Has `drawing` play `clip` from its start, and `after` once that is over. Its pieces melt into it
-- from the pose they were seen in; to and from its sleeping body, what shows changes in one frame, and it
-- breathes there from its own moment, so that those that fall asleep at once do not breathe as one.
local function change(drawing: Drawing, clip: string, after: string?)
	drawing.clip, drawing.after, drawing.seconds = clip, after, 0
	if CreaturePose.lying(drawing.creature, clip) then
		drawing.pose, drawing.seconds = nil, drawing.phase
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

-- Whether there is any drawing to move or to change: without one, a frame costs nothing here.
function CreatureDrawings.any(): boolean
	return next(drawings) ~= nil or CreatureArrivals.any()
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

-- Has the clips of the drawing `model` go `pace` times as fast as they were made, from now on.
function CreatureDrawings.pace(model: Model, pace: number)
	local drawing = drawings[model]
	if drawing then
		drawing.pace = pace
	end
end

-- Moves `drawing` on by `seconds`: its sleeping body while it lies in it, with its pieces hidden
-- where they are, or else its pieces.
local function animate(drawing: Drawing, seconds: number)
	local creature = drawing.creature
	drawing.seconds += seconds * drawing.pace
	local clip = creature.Clips[drawing.clip]
	if clip and not clip.Loop and drawing.after and drawing.seconds >= clip.Seconds then
		change(drawing, drawing.after, nil)
	end
	local scale = drawing.scale
	local origin = originOf(drawing.pivot, drawing.drop * scale)
	local lying = CreaturePose.lying(creature, drawing.clip)
	drawing.settled = drawing.clip
	if lying then
		local blown, snoutAt = CreatureSleeper.breathe(drawing, lying, origin, send)
		CreatureLevels.blow(drawing.bubble, blown, snoutAt, send)
		return
	end
	local pose = CreaturePose.at(creature, drawing.clip, drawing.seconds)
	if drawing.from and drawing.blendLeft > 0 then
		local share = 1 - drawing.blendLeft / CreatureView.BlendSeconds
		pose = CreaturePose.blend(drawing.from, pose, share)
		drawing.blendLeft -= seconds
		drawing.settled = nil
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

-- Leaves `drawing`, a near one with no turn to move, in the pose of the clip it was going to: it would
-- stay as it was seen last, halfway through a stride, for as long as it has none.
local function settle(drawing: Drawing)
	if CreatureLevels.isSettled(drawing) then
		return
	end
	if drawing.after then
		change(drawing, drawing.after, nil)
	end
	drawing.from, drawing.blendLeft = nil, 0
	animate(drawing, 0)
	drawing.placed, drawing.placedNear = drawing.pivot, true
end

-- Whether `drawing` skips this frame: some way off it does after each one it moves in, unless something
-- moved it or what shows of it is about to change.
local function skips(drawing: Drawing): boolean
	return drawing.distance > CreatureView.EveryFrameStuds
		and not drawing.rested
		and drawing.placed == drawing.pivot
		and drawing.placedNear
		and drawing.shownClip == drawing.clip
end

-- Sees where every drawing in the world is from `camera` and at which level: what shows of the far ones
-- follows them, with their snore, and the near ones are left in `nearby`.
local function look(camera: Vector3?)
	for model, drawing in drawings do
		if model.Parent == nil then
			continue
		end
		local pivot = model:GetPivot()
		local distance = if camera then (camera - pivot.Position).Magnitude else 0
		drawing.pivot, drawing.distance, drawing.scale = pivot, distance, model:GetScale()
		drawing.near = CreatureLevels.isNear(drawing.near, distance)
		if drawing.near then
			table.insert(nearby, drawing)
		else
			follow(drawing)
			-- Its face goes first: without it what shows is written again, which bursts a bubble.
			Expressions.hide(model)
			CreatureLevels.show(drawing)
			if clock >= drawing.due then
				local origin = originOf(pivot, drawing.drop * drawing.scale)
				FarSnore.blow(drawing, origin, clock, send)
			end
		end
	end
end

-- What the drawing `model` shows on its face whenever it goes with its clip.
function CreatureDrawings.face(model: Model, face: BeastViewTypes.Face)
	Expressions.want(model, if face == "Plain" then nil else face)
end

-- The one loop of the module, every frame: changes a few of the drawings whose variant arrived, picks
-- each drawing's level by how far it is from `camera`, and moves the nearest ones, all in one call to
-- the engine. The ones out of the world, which wait for a pen, cost nothing.
function CreatureDrawings.step(seconds: number, camera: Vector3?)
	if CreatureArrivals.any() then
		dressSome(camera)
	end
	clock += seconds
	look(camera)
	local moving = CreatureLevels.moving(nearby)
	for place, drawing in nearby do
		if place <= moving and skips(drawing) then
			drawing.seconds += seconds * drawing.pace
			drawing.blendLeft -= seconds
			drawing.rested = true
		elseif place <= moving then
			-- One that is near, new or on another clip, as others may be at once, takes its turn again.
			local anew = drawing.distance <= CreatureView.EveryFrameStuds
				or drawing.placed == nil
				or drawing.shownClip ~= drawing.clip
			drawing.rested = anew and not drawing.odd
			animate(drawing, seconds)
			drawing.placed, drawing.placedNear = drawing.pivot, true
		else
			settle(drawing)
			follow(drawing)
			-- It stops where it is, but no bubble stays on the snout of one that does not breathe.
			CreatureLevels.burst(drawing.bubble)
		end
		CreatureLevels.show(drawing)
	end
	Expressions.step(nearby, seconds)
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- Emptied now, not at the next step: they would keep what is destroyed meanwhile.
	table.clear(nearby)
	table.clear(parts)
	table.clear(places)
end

return CreatureDrawings
