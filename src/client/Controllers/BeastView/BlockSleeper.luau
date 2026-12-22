--!strict
-- BlockSleeper: the sleep of a beast drawn with blocks, which has no clips: the block of its body
-- swells and comes back, slowly, resting on its base, and a bubble grows on its snout and bursts. Nothing else of it
-- moves. BeastBlocks hands it the drawings that are not still, BeastView says what each one does and
-- calls `step` every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local CreatureLevels = require(script.Parent.CreatureLevels)
local CreaturePose = require(script.Parent.CreaturePose)

-- A drawing that can sleep, with its body's size and place and its snout, both from its pivot, all at
-- scale 1.
type Sleeper = {
	model: Model,
	body: BasePart,
	size: Vector3,
	place: CFrame,
	snout: Vector3,
	asleep: boolean,
	near: boolean,
	seconds: number,
	-- The size its body was last given; nil while it is at rest.
	written: Vector3?,
	-- Where the drawing was when its body was last written, and the pivot the engine gave back then.
	-- They differ by a rounding, which would add up breath after breath.
	pivot: CFrame?,
	echo: CFrame?,
	-- Made the first time it snores.
	bubble: CreatureLevels.Bubble?,
}

local SLEEP = "Sleep"
local BREATH, BUBBLE = CreatureView.BlockBreath, CreatureView.Bubble

local BlockSleeper = {}

local sleepers: { [Model]: Sleeper } = {}
-- The bubbles of a frame and where they go: the step fills them again every frame.
local parts: { BasePart }, places: { CFrame } = {}, {}

-- Has `model`, a drawing whose PrimaryPart is its body and whose snout is at `snout` from its pivot,
-- do `clip` from now on. It is called with the drawing at scale 1.
function BlockSleeper.add(model: Model, snout: Vector3, clip: string)
	local body = assert(model.PrimaryPart, "BlockSleeper: the drawing has no body")
	sleepers[model] = {
		model = model,
		body = body,
		size = body.Size,
		place = model:GetPivot():ToObjectSpace(body.CFrame),
		snout = snout,
		asleep = clip == SLEEP,
		near = true,
		seconds = 0,
		written = nil,
		pivot = nil,
		echo = nil,
		bubble = nil,
	}
	model.Destroying:Once(function()
		sleepers[model] = nil
	end)
end

-- Has `part` go to `place` at the end of the step, with every other bubble.
local function send(part: BasePart, place: CFrame)
	table.insert(parts, part)
	table.insert(places, place)
end

-- Where the drawing of `sleeper` is.
local function pivotOf(sleeper: Sleeper): CFrame
	local pivot = sleeper.model:GetPivot()
	return if sleeper.pivot and pivot == sleeper.echo then sleeper.pivot else pivot
end

-- Gives the body of `sleeper`, of a drawing at `pivot` and `scale`, the size `size`, with its base
-- where it is at rest. The body carries the pivot of the drawing, so its offset takes back what the
-- body rises.
local function shape(sleeper: Sleeper, pivot: CFrame, scale: number, size: Vector3)
	local body, place = sleeper.body, sleeper.place
	local rise = (size.Y - sleeper.size.Y * scale) / 2
	local at = place.Rotation + (place.Position * scale + Vector3.new(0, rise, 0))
	body.Size = size
	body.CFrame = pivot * at
	body.PivotOffset = at:Inverse()
	sleeper.pivot, sleeper.echo = pivot, sleeper.model:GetPivot()
end

-- Leaves `sleeper` at rest and without a bubble.
local function rest(sleeper: Sleeper)
	if sleeper.bubble then
		CreatureLevels.burst(sleeper.bubble)
	end
	if sleeper.written then
		sleeper.written = nil
		local scale = sleeper.model:GetScale()
		shape(sleeper, pivotOf(sleeper), scale, sleeper.size * scale)
	end
end

-- Has the drawing `model` do `clip`: it breathes in Sleep, from the start of a breath, and is at
-- rest in any other. Nothing for a drawing that is not one of blocks or that is still.
function BlockSleeper.play(model: Model, clip: string)
	local sleeper = sleepers[model]
	if sleeper == nil or sleeper.asleep == (clip == SLEEP) then
		return
	end
	sleeper.asleep, sleeper.seconds = clip == SLEEP, 0
	rest(sleeper)
end

-- Stops moving the drawing `model`. Destroying it does the same.
function BlockSleeper.release(model: Model)
	sleepers[model] = nil
end

-- Whether there is any drawing to move: without one, a frame costs nothing here.
function BlockSleeper.any(): boolean
	return next(sleepers) ~= nil
end

-- The radius of the bubble `seconds` into a breath, for a beast of normal size: it grows until the
-- breath ends, and then it is gone for a while.
local function radiusAt(seconds: number): number
	return BUBBLE.Radius * math.max(0, 1 - (BREATH.Seconds - seconds) / BUBBLE.Seconds)
end

-- Gives the body of `sleeper` the size of this instant of its breath, once it is different enough
-- to be seen, and its bubble its size and place over the snout of a drawing at `pivot`.
local function breathe(sleeper: Sleeper, pivot: CFrame)
	local scale = sleeper.model:GetScale()
	local size = sleeper.size * CreaturePose.growth(BREATH, sleeper.seconds) * scale
	local written = sleeper.written
	if written == nil or math.abs(size.Y - written.Y) >= CreatureView.BlockStep then
		sleeper.written = size
		shape(sleeper, pivot, scale, size)
	end
	local radius = radiusAt(sleeper.seconds) * scale
	if radius > 0 or sleeper.bubble then
		local bubble = sleeper.bubble or CreatureLevels.newBubble(sleeper.model)
		sleeper.bubble = bubble
		local at = if radius > 0 then pivot * (sleeper.snout * scale) else nil
		CreatureLevels.blow(bubble, radius, at, send)
	end
end

-- Moves the sleep of every drawing on by `seconds`, seen from `camera`: only the near ones show it.
function BlockSleeper.step(seconds: number, camera: Vector3?)
	for _, sleeper in sleepers do
		if not sleeper.asleep then
			continue
		end
		sleeper.seconds = (sleeper.seconds + seconds) % BREATH.Seconds
		local pivot = pivotOf(sleeper)
		local distance = if camera then (camera - pivot.Position).Magnitude else 0
		sleeper.near = CreatureLevels.isNear(sleeper.near, distance)
		if sleeper.near then
			breathe(sleeper, pivot)
		else
			rest(sleeper)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(places)
	end
end

return BlockSleeper
