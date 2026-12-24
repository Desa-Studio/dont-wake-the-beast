--!strict
-- Trail: the guide of the tutorial on the ground: flat arrows that come out from under the feet of the
-- player and run along the way to the target, round every corner of it (spec 005, C06). Each arrow is
-- two neon bars over two dark ones a little bigger, its edge. They are made once, and only moved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Theme = require(script.Parent.Parent.Parent.UI.Theme)

type Point = WorldLayout.Point

local NAME = "TutorialTrail"
local COLOR, EDGE_COLOR = Theme.Guide.Ring.Color, Theme.Guide.Arrow.Outline
-- How many arrows there are, `GAP` studs from each other: those nearest to the player.
local COUNT = 26
local GAP = 4.6
-- How many studs per second they run.
local RUN = 7
-- How far from the player they come out and how short of the target they go in, so that they cover
-- neither, and the studs they take to grow from the `LEAST` of their size to all of it, and to shrink at the end.
local START, STOP = 2.2, 5
local GROW, LEAST = 3, 0.1
-- An arrow: the length of each of its two bars, which meet at its tip at a right angle, how wide and
-- thick they are, and how far the dark edge sticks out.
local LONG, WIDE, THICK = 2.6, 0.95, 0.12
local EDGE = 0.22
-- How high the arrows lie, and the edge under them.
local HEIGHT, EDGE_DROP = 0.42, 0.06
-- The wave that lifts them as it runs to the target: how high, how long and how fast in radians.
local HOP, WAVE, WAVE_SPEED = 0.35, 18, 6
-- How far before and behind an arrow its direction is taken from: it turns through a corner, not at it.
local AHEAD = 1.4
-- How much the size of an arrow must change for it to be resized.
local SIZE_STEP = 0.08

export type Handle = {
	-- Draws it along `way`, from the player to the target, `seconds` after the last time.
	read place: (way: { Point }, seconds: number) -> (),
	read hide: () -> (),
	read destroy: () -> (),
}

-- A bar of an arrow of its whole size: where it goes from the tip, which looks to -z.
type Bar = { read size: Vector3, read frame: CFrame, read color: Color3 }
type ArrowParts = { read model: Model, read parts: { Part }, scale: number }

-- Every arrow, how far they have run, in studs up to GAP, and their wave, in radians. `parts` and
-- `frames` are what moves this time, kept so that a frame makes no tables.
type Row = {
	read arrows: { ArrowParts },
	read parts: { BasePart },
	read frames: { CFrame },
	run: number,
	wave: number,
}

local Trail = {}

-- The two bars of an L that is `long` and `wide`, with its corner `lead` studs before the tip.
local function barsOf(long: number, wide: number, lead: number, y: number, color: Color3): { Bar }
	local corner = CFrame.new(0, y, -lead) * CFrame.Angles(0, math.pi / 4, 0)
	return {
		{
			size = Vector3.new(wide, THICK, long),
			frame = corner * CFrame.new(-wide / 2, 0, long / 2),
			color = color,
		},
		{
			size = Vector3.new(long - wide, THICK, wide),
			frame = corner * CFrame.new(-(wide + long) / 2, 0, wide / 2),
			color = color,
		},
	}
end

local BARS: { Bar } = barsOf(LONG, WIDE, 0, 0, COLOR)
-- The corner of the edge is as far out as its sides are.
for _, bar in barsOf(LONG + 2 * EDGE, WIDE + 2 * EDGE, EDGE * math.sqrt(2), -EDGE_DROP, EDGE_COLOR) do
	table.insert(BARS, bar)
end
table.freeze(BARS)

local function buildArrow(): ArrowParts
	local model = Instance.new("Model")
	model.Name = "Arrow"
	local parts: { Part } = {}
	for _, bar in BARS do
		local part = Instance.new("Part")
		part.Size = bar.size
		part.Color = bar.color
		part.Material = Enum.Material.Neon
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
		table.insert(parts, part)
	end
	return { model = model, parts = parts, scale = 1 }
end

local function resize(arrow: ArrowParts, scale: number)
	if math.abs(arrow.scale - scale) < SIZE_STEP and (scale < 1 or arrow.scale == 1) then
		return
	end
	arrow.scale = scale
	for index, bar in BARS do
		arrow.parts[index].Size = bar.size * scale
	end
end

-- The point of `way` that is `studs` along it; its ends for less and for more.
local function pointAt(way: { Point }, studs: number): Vector3
	local left = math.max(studs, 0)
	for index = 2, #way do
		local from, to = way[index - 1], way[index]
		local length = math.sqrt((to.x - from.x) ^ 2 + (to.z - from.z) ^ 2)
		if left <= length and length > 0 then
			local share = left / length
			return Vector3.new(
				from.x + (to.x - from.x) * share,
				0,
				from.z + (to.z - from.z) * share
			)
		end
		left -= length
	end
	local last = way[#way]
	return Vector3.new(last.x, 0, last.z)
end

-- Where the arrow `studs` along `way` goes, looking where the way does.
local function frameAt(way: { Point }, studs: number, height: number): CFrame
	local at = pointAt(way, studs) + Vector3.new(0, height, 0)
	local before, after = pointAt(way, studs - AHEAD), pointAt(way, studs + AHEAD)
	return if (after - before).Magnitude > 0.01
		then CFrame.lookAlong(at, after - before)
		else CFrame.new(at)
end

-- Lays the arrows of `row` along `way`. Returns how many of them the way takes. They are counted from
-- the target, so they do not move with the player.
local function lay(row: Row, way: { Point }): number
	local stop = PathRules.lengthOf(way) - STOP
	local count = math.max(math.floor((stop - START + row.run) / GAP), 0)
	local first, last = stop - GAP * count + row.run, START + GAP * COUNT
	local arrows, parts, frames = row.arrows, row.parts, row.frames
	table.clear(parts)
	table.clear(frames)
	for index = 1, math.min(count, COUNT) do
		local studs = first + GAP * (index - 1)
		local room = math.min(studs - START, stop - studs, last - studs)
		local scale = math.clamp(room / GROW, LEAST, 1)
		resize(arrows[index], scale)
		local lift = HOP * math.max(math.sin(studs * 2 * math.pi / WAVE - row.wave), 0)
		local frame = frameAt(way, studs, HEIGHT + lift)
		for at, bar in BARS do
			table.insert(parts, arrows[index].parts[at])
			table.insert(frames, frame * (bar.frame.Rotation + bar.frame.Position * scale))
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	return math.min(count, COUNT)
end

-- Makes the arrows, hidden, under `parent`.
function Trail.new(parent: Instance): Handle
	local folder = Instance.new("Folder")
	folder.Name = NAME
	folder.Parent = parent
	local arrows: { ArrowParts } = {}
	for _ = 1, COUNT do
		table.insert(arrows, buildArrow())
	end
	local row: Row = { arrows = arrows, parts = {}, frames = {}, run = 0, wave = 0 }

	local function show(count: number)
		for index, arrow in arrows do
			local wanted = if index <= count then folder else nil
			if arrow.model.Parent ~= wanted then
				arrow.model.Parent = wanted
			end
		end
	end
	return table.freeze({
		place = function(way: { Point }, seconds: number)
			row.run = (row.run + RUN * seconds) % GAP
			row.wave = (row.wave + WAVE_SPEED * seconds) % (2 * math.pi)
			show(lay(row, way))
		end,
		hide = function()
			show(0)
		end,
		destroy = function()
			for _, arrow in arrows do
				arrow.model:Destroy()
			end
			folder:Destroy()
		end,
	})
end

return Trail
