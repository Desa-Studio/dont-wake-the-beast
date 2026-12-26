--!strict
-- CreatureLevels: how much of each drawing shows. It decides which drawings are near enough to show
-- their pieces and how many of those move, shows the parts of the level of each one, and takes the
-- glow off every drawing while the client shows less (Types/Creature.Detail). It also gives each new
-- drawing the scale of its size. CreatureDrawings and BlockSleeper ask it every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local CreaturePose = require(script.Parent.CreaturePose)
local CreatureTemplates = require(script.Parent.CreatureTemplates)

-- What a snore bubble looks like: how much it lets through, from 0 to 1, and its color.
export type BubbleLook = { read Through: number, read Color: Color3 }

-- A snore bubble: its part, whether it shows, the look it was last given, and the radius it was last drawn
-- with and the place it was over.
export type Bubble = {
	part: BasePart,
	shown: boolean,
	look: BubbleLook?,
	radius: number,
	at: Vector3,
}

-- What a drawing of a creature says of what it shows.
export type Leveled = {
	creature: Creature.Creature,
	pieces: { [string]: BasePart },
	asleep: BasePart?,
	asleepGlow: BasePart?,
	farSleep: BasePart,
	farStand: BasePart,
	bubble: Bubble,
	clip: string,
	-- The one it plays when that one ends; nil for one that nothing follows.
	after: string?,
	-- The clip whose pose it was last seen whole in; nil while it melts into another one.
	settled: string?,
	near: boolean,
	distance: number,
	-- The level and the clip its parts last showed, so that they change only when it does.
	-- Nothing before they are first shown.
	shownNear: boolean?,
	shownClip: string?,
	writtenHeight: number?,
}

local NEAR: BubbleLook =
	table.freeze({ Through = CreatureView.BubbleThrough, Color = CreatureView.BubbleColor })

local CreatureLevels = {}

local detail: Creature.Detail = "High"
-- The parts that glow of every drawing there is.
local glowing: { [Model]: { BasePart } } = {}

local function light(parts: { BasePart })
	local material = if detail == "Low" then CreatureView.Material else Enum.Material.Neon
	for _, part in parts do
		part.Material = material
	end
end

-- Shows as much as `wanted` says from now on, in the drawings there are and in the new ones. The
-- near and the moving ones change in the next step.
function CreatureLevels.setDetail(wanted: Creature.Detail)
	if wanted == detail then
		return
	end
	detail = wanted
	for _, parts in glowing do
		light(parts)
	end
end

-- Whether little shows of the drawings.
function CreatureLevels.isLow(): boolean
	return detail == "Low"
end

-- How many times the size of a normal beast one of `size` is drawn. An unknown size is normal.
function CreatureLevels.scaleOf(size: string?): number
	return if size then CreatureView.Sizes[size] or 1 else 1
end

-- Follows what glows of `model` as it is now, until it is destroyed.
function CreatureLevels.follow(model: Model)
	local parts = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
			table.insert(parts, part)
		end
	end
	if #parts == 0 then
		glowing[model] = nil
		return
	end
	if glowing[model] == nil then
		model.Destroying:Once(function()
			glowing[model] = nil
		end)
	end
	glowing[model] = parts
	if detail == "Low" then
		light(parts)
	end
end

-- Finishes `model`, a drawing just built at its normal size: gives it the scale of `size`, which
-- Model:GetScale() says from then on, and follows its glow.
function CreatureLevels.finish(model: Model, size: string?)
	local scale = CreatureLevels.scaleOf(size)
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	CreatureLevels.follow(model)
end

-- Whether a drawing `distance` studs from the camera is near, being so already or not (`was`): it
-- changes only once it is past the margin of the switch.
function CreatureLevels.isNear(was: boolean, distance: number): boolean
	local switch = if detail == "Low"
		then CreatureView.Low.SwitchStuds
		else CreatureView.SwitchStuds
	local margin = if was then CreatureView.SwitchMargin else -CreatureView.SwitchMargin
	return distance <= switch + margin
end

-- Whether `drawing` shows the pose of its clip, and nothing is left for it to end.
function CreatureLevels.isSettled(drawing: Leveled): boolean
	return drawing.after == nil and drawing.settled == drawing.clip
end

-- How soon `drawing` moves when not all do: the ones that go somewhere, those that change their pose,
-- and the rest. One that stands still with its legs still is seen by nobody, and one that slides, by
-- everybody.
local function turnOf(drawing: Leveled): number
	if CreaturePose.goes(drawing.after or drawing.clip) then
		return 1
	end
	return if CreatureLevels.isSettled(drawing) then 3 else 2
end

local function goingFirst(a: Leveled, b: Leveled): boolean
	local turnA, turnB = turnOf(a), turnOf(b)
	return if turnA == turnB then a.distance < b.distance else turnA < turnB
end

-- How many of the drawings of `nearby` move this frame. When not all of them do, it puts the
-- ones that go somewhere first, then those that change their pose, and then the nearest.
function CreatureLevels.moving<T>(nearby: { T & Leveled }): number
	local allowed = CreatureTemplates.maxAnimated()
	if detail == "Low" then
		allowed = math.min(allowed, CreatureView.Low.MaxAnimated)
	end
	if #nearby > allowed then
		table.sort(nearby, goingFirst)
	end
	return math.min(#nearby, allowed)
end

local function showPart(part: BasePart, shown: boolean)
	part.Transparency = if shown then 0 else 1
end

-- A new snore bubble under `model`, hidden.
function CreatureLevels.newBubble(model: Model): Bubble
	local part = CreatureTemplates.bubble()
	part.CFrame = model:GetPivot()
	part.Parent = model
	return { part = part, shown = false, look = nil, radius = 0, at = Vector3.zero }
end

-- Hides `bubble`.
function CreatureLevels.burst(bubble: Bubble)
	if bubble.shown then
		bubble.shown = false
		showPart(bubble.part, false)
	end
end

-- Draws `bubble` with `radius` over a snout that is at `at` in the world, handing `send` its place, with the
-- look `wanted` or that of a near one; without a place it is hidden. The engine is told only what can be seen
-- to change.
function CreatureLevels.blow(
	bubble: Bubble,
	radius: number,
	at: Vector3?,
	send: (part: BasePart, place: CFrame) -> (),
	wanted: BubbleLook?
)
	if at == nil then
		CreatureLevels.burst(bubble)
		return
	end
	local bubbleLook = wanted or NEAR
	local appears = not bubble.shown or bubble.look ~= bubbleLook
	if appears then
		bubble.shown, bubble.look = true, bubbleLook
		bubble.part.Transparency, bubble.part.Color = bubbleLook.Through, bubbleLook.Color
	end
	local step = CreatureView.BubbleStep
	local grew = math.abs(radius - bubble.radius) >= step
	if appears or grew or (at - bubble.at).Magnitude >= step then
		bubble.radius, bubble.at = radius, at
		bubble.part.Size = Vector3.one * (2 * radius)
		send(bubble.part, CFrame.new(at + Vector3.new(0, CreatureView.BubbleLift * radius, 0)))
	end
end

-- Shows the sleeping body of a near drawing that lies in it, the pieces of any other near one but
-- those its clip hides, or the one far mesh of a far one: asleep or standing.
function CreatureLevels.show(drawing: Leveled)
	if drawing.shownNear == drawing.near and drawing.shownClip == drawing.clip then
		return
	end
	drawing.shownNear, drawing.shownClip = drawing.near, drawing.clip
	local clip = drawing.creature.Clips[drawing.clip]
	local hidden = if clip then clip.Hidden else {}
	local lies = CreaturePose.lying(drawing.creature, drawing.clip) ~= nil
	for name, part in drawing.pieces do
		showPart(part, drawing.near and not lies and table.find(hidden, name) == nil)
	end
	if drawing.asleep then
		showPart(drawing.asleep, drawing.near and lies)
	end
	if drawing.asleepGlow then
		showPart(drawing.asleepGlow, drawing.near and lies)
	end
	local asleep = CreaturePose.asleep(drawing.clip)
	showPart(drawing.farSleep, not drawing.near and asleep)
	showPart(drawing.farStand, not drawing.near and not asleep)
	if not drawing.near or not asleep then
		CreatureLevels.burst(drawing.bubble)
		-- Its sleeping body is hidden: it is written on the first frame it shows again.
		drawing.writtenHeight = nil
	end
end

return CreatureLevels
