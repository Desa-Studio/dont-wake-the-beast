--!strict
-- Herd: the drawings of the beasts of one pen, which stroll and sleep in it as Rules/PenWalkRules says
-- (decision D99), each in its place of Rules/PenLayoutRules, so that none is inside another. A drawing
-- stands for the stand-in part of a beast, which stays the same for as long as the beast is in the pen
-- (World/PenShow). One that leaves moves nobody; when one comes, all of them make room for it. Drawings
-- no pen shows wait in Spares.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local BedRules = require(ReplicatedStorage.Shared.Rules.BedRules)
local PenLayoutRules = require(ReplicatedStorage.Shared.Rules.PenLayoutRules)
local PenWalkRules = require(ReplicatedStorage.Shared.Rules.PenWalkRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local WorldViews = require(ReplicatedStorage.Shared.Types.WorldViews)
local Bodies = require(script.Parent.Bodies)
local Spares = require(script.Parent.Spares)

-- One beast of a pen. `root` is the part that carries the pivot of a creature, nil for a drawing of
-- blocks. `slot` is the number of its stand-in, `height` where the middle of its body is at its whole
-- size, `size` the scale of that and `shrink` how many times that a giant is drawn in a pen. `from` is
-- where it was when it left for a new place, `gone` seconds ago. `hop` is how much of a hop a drawing of
-- blocks has done, from 0 to 1.
type Walker = {
	drawing: Model,
	root: BasePart?,
	species: string?,
	key: string,
	slot: number,
	height: number,
	size: number,
	shrink: number,
	clip: string,
	walk: PenWalkRules.Walk,
	from: PenWalkRules.Walk?,
	gone: number,
	hop: number,
}

export type Herd = {
	index: number,
	parent: Instance,
	beastView: ClientContext.BeastViewController,
	creatures: Bodies.Creatures,
	walkers: { [BasePart]: Walker },
	-- The places of its beasts; nil while it has had none.
	layout: PenLayoutRules.Layout?,
	-- Whether its beasts were drawn before: one that comes later comes from the delivery zone.
	isDrawn: boolean,
	-- Seconds since the herd last moved.
	waited: number,
}

-- How a herd moves: whether it strolls at all, and how long it waits from one move to the next.
export type Pace = { read walks: boolean, read wait: number }

-- Who gets up in the Dream Bed of the plot, and the species of who has just leapt from it.
export type FromBed = { read rising: WorldViews.Riser?, read leapt: string? }

local WALK, IDLE, SLEEP = "Walk", "Idle", "Sleep"
local NO_CREATURES: Bodies.Creatures = {}

local Herd = {}

local function textOf(part: BasePart, name: string): string?
	local value = part:GetAttribute(name)
	return if type(value) == "string" then value else nil
end

-- Whether `part` stands for a beast like `riser`.
local function isLike(part: BasePart, riser: WorldViews.Riser): boolean
	return textOf(part, "Species") == riser.species
		and textOf(part, "Mutation") == riser.mutation
		and textOf(part, CreatureView.SizeAttribute) == riser.size
end

-- Whether the beast `part` stands for is drawn as its creature now.
local function isCreature(herd: Herd, part: BasePart): boolean
	return herd.beastView.isCreature(textOf(part, "Species"))
end

-- What tells the drawing of one beast from that of another.
local function keyOf(herd: Herd, part: BasePart): string
	local size = textOf(part, CreatureView.SizeAttribute)
	local species, mutation = textOf(part, "Species"), textOf(part, "Mutation")
	return `{species}|{mutation}|{size}|{isCreature(herd, part)}`
end

-- The number of the spot of the stand-in `part`, which its name ends in.
local function slotOf(part: BasePart): number
	return tonumber(string.match(part.Name, "%d+$")) or 1
end

-- A new herd, still without beasts, on the pen of plot `index`, that draws under `parent`.
function Herd.new(index: number, parent: Instance, ctx: ClientContext.ClientContext): Herd
	return {
		index = index,
		parent = parent,
		beastView = ctx.BeastView,
		creatures = ctx.deps.creatures or NO_CREATURES,
		walkers = {},
		layout = nil,
		isDrawn = false,
		-- The far herds do not all move in the same frame.
		waited = BeastLook.ViewCheckSeconds * index / WorldConfig.PlotCount,
	}
end

-- Where the drawing of `walker` goes now, `scale` times its whole size.
local function placeOf(walker: Walker, scale: number): CFrame
	local walk = walker.walk
	local up = walker.height * scale + PenWalk.HopStuds * math.sin(math.pi * walker.hop)
	return CFrame.new(walk.x, up, walk.z) * CFrame.Angles(0, walk.heading, 0)
end

-- How many times its whole size `walker` is drawn.
local function scaleOf(herd: Herd, walker: Walker): number
	return walker.shrink * if herd.layout then herd.layout.scale else 1
end

-- Puts the drawing of `walker` where it is now. Of a creature it moves the root alone: BeastView has
-- the rest follow in its next step, and moving every piece here too would cost as much again.
local function place(herd: Herd, walker: Walker)
	local at = placeOf(walker, scaleOf(herd, walker))
	if walker.root then
		walker.root.CFrame = at
	else
		walker.drawing:PivotTo(at)
	end
end

-- Puts the drawing of `walker` in the reserve.
local function spare(walker: Walker)
	Spares.give(walker.key, walker.drawing, walker.size, walker.species, walker.root == nil)
end

-- Shows the drawing of `walker`, whole and as big as it goes, where it is now: BeastView would have its
-- pieces follow a frame late.
local function show(herd: Herd, walker: Walker)
	walker.drawing:ScaleTo(walker.size * scaleOf(herd, walker))
	walker.drawing:PivotTo(placeOf(walker, scaleOf(herd, walker)))
	walker.drawing.Parent = herd.parent
end

-- What a beast that is at `walk` does.
local function clipOf(walk: PenWalkRules.Walk): string
	return if walk.moving then WALK elseif walk.asleep then SLEEP else IDLE
end

-- Shares the pen out again between `parts`: the stand-ins of all its beasts.
local function layOut(herd: Herd, parts: { [BasePart]: boolean })
	local bodies: { PenLayoutRules.Body } = {}
	for part in parts do
		local species, size = textOf(part, "Species"), textOf(part, CreatureView.SizeAttribute)
		table.insert(bodies, (Bodies.of(slotOf(part), species, size, herd.creatures)))
	end
	herd.layout = PenLayoutRules.layout(herd.index, bodies)
end

-- Where the beast of `slot` is at `now`; without a time, on its place and awake.
local function whereAt(herd: Herd, slot: number, now: number?): PenWalkRules.Walk
	local layout = assert(herd.layout, "Herd: a herd with beasts has a layout")
	if now then
		return PenWalkRules.at(layout, slot, now)
	end
	local walk = PenWalkRules.at(layout, slot, 0)
	return { x = walk.x, z = walk.z, heading = walk.heading, moving = false, asleep = false }
end

-- A drawing of the beast `part` stands for, from the spares or new, that walks or rests.
local function drawingFor(herd: Herd, part: BasePart, key: string, clip: string): Model
	local drawing = Spares.take(key)
	if drawing then
		herd.beastView.playDrawing(drawing, clip)
		return drawing
	end
	return herd.beastView.buildDrawing({
		name = "PenBeast",
		species = textOf(part, "Species"),
		mutation = textOf(part, "Mutation"),
		size = textOf(part, CreatureView.SizeAttribute),
		clip = clip,
	})
end

-- The part that carries the pivot of `drawing` when it is a creature: only one has a standing box.
local function rootOf(herd: Herd, drawing: Model): BasePart?
	return if herd.beastView.standingBox(drawing) then drawing.PrimaryPart else nil
end

-- The beast `part` stands for.
local function born(herd: Herd, part: BasePart, now: number?): Walker
	local slot, key = slotOf(part), keyOf(herd, part)
	local walk = whereAt(herd, slot, now)
	local clip = clipOf(walk)
	local drawing = drawingFor(herd, part, key, clip)
	local species, size = textOf(part, "Species"), textOf(part, CreatureView.SizeAttribute)
	local _, shrink = Bodies.of(slot, species, size, herd.creatures)
	return {
		drawing = drawing,
		root = rootOf(herd, drawing),
		species = species,
		key = key,
		slot = slot,
		height = part.Position.Y,
		size = drawing:GetScale(),
		shrink = shrink,
		clip = clip,
		walk = walk,
		from = nil,
		gone = 0,
		hop = 0,
	}
end

-- Has the beasts that wear blocks because the meshes of their creature had not arrived wear their
-- creature once it has, right where they are.
function Herd.refresh(herd: Herd)
	Spares.clearBlocks(herd.beastView)
	for part, walker in herd.walkers do
		if walker.root == nil and herd.beastView.isCreature(walker.species) then
			walker.drawing:Destroy()
			walker.key, walker.hop = keyOf(herd, part), 0
			walker.drawing = drawingFor(herd, part, walker.key, walker.clip)
			walker.size = walker.drawing:GetScale()
			walker.root = rootOf(herd, walker.drawing)
			show(herd, walker)
		end
	end
end

-- Has `walker` leave for its place in the layout there is now, as big as it goes in it.
local function move(herd: Herd, walker: Walker, now: number?)
	walker.drawing:ScaleTo(walker.size * scaleOf(herd, walker))
	if now then
		walker.from, walker.gone = walker.walk, 0
	else
		walker.walk = whereAt(herd, walker.slot, nil)
	end
	walker.drawing:PivotTo(placeOf(walker, scaleOf(herd, walker)))
end

-- Draws the beasts `stands` stand for: a new one appears and the rest make room for it; one that is gone
-- gives its drawing back and the rest go on as they were. `now` is the server's time, or nil when the
-- herd does not walk. What `bed` says of the Dream Bed (BedView): one like `rising` is not here yet, and one of the species
-- `leapt` comes from there. The others come from the gate.
function Herd.match(herd: Herd, stands: { Instance }, now: number?, bed: FromBed?)
	local rising = if bed then bed.rising else nil
	local leapt = if bed then bed.leapt else nil
	local parts: { [BasePart]: boolean } = {}
	local fresh: { BasePart } = {}
	for _, part in stands do
		if part:IsA("BasePart") then
			local isFresh = herd.walkers[part] == nil
			if isFresh and rising and isLike(part, rising) then
				rising = nil
				continue
			end
			parts[part] = true
			if isFresh then
				table.insert(fresh, part)
			end
		end
	end
	-- Those that go first: a new one may take their drawings.
	for part, walker in herd.walkers do
		if not parts[part] then
			herd.walkers[part] = nil
			spare(walker)
		end
	end
	local isDrawn = herd.isDrawn
	herd.isDrawn = true
	if #fresh == 0 then
		return
	end
	layOut(herd, parts)
	for _, walker in herd.walkers do
		move(herd, walker, now)
	end
	for _, part in fresh do
		local walker = born(herd, part, now)
		if isDrawn and now then
			if leapt and walker.species == leapt then
				walker.walk, leapt = BedRules.landing(herd.index), nil
			else
				walker.walk = PenWalkRules.door(herd.index)
			end
			walker.from, walker.gone = walker.walk, 0
		end
		show(herd, walker)
		herd.walkers[part] = walker
	end
end

-- Moves the hop of a beast of blocks on: it goes on while it walks, and lands when it stops.
local function hop(walker: Walker, seconds: number, near: boolean)
	local done = walker.hop
	if walker.root or (done == 0 and not walker.walk.moving) then
		return
	end
	done += seconds / PenWalk.HopSeconds
	if not near or (done >= 1 and not walker.walk.moving) then
		-- From afar it would only flicker.
		walker.hop = 0
	else
		walker.hop = done % 1
	end
end

-- Has the drawing of `walker` do what it does now.
local function play(herd: Herd, walker: Walker)
	local clip = clipOf(walker.walk)
	if walker.clip ~= clip then
		walker.clip = clip
		herd.beastView.playDrawing(walker.drawing, clip)
	end
end

-- Stops `walker` where it is, awake.
local function halt(herd: Herd, walker: Walker)
	local walk = walker.walk
	-- It goes on from here to where it would have been.
	walker.from, walker.gone = walk, 0
	if walk.moving or walk.asleep or walker.hop > 0 then
		walker.walk =
			{ x = walk.x, z = walk.z, heading = walk.heading, moving = false, asleep = false }
		walker.hop = 0
		play(herd, walker)
		place(herd, walker)
	end
end

-- Moves `walker` on by `seconds`, up to `now`. The drawing of one that rests is not touched.
local function stroll(herd: Herd, walker: Walker, seconds: number, now: number, near: boolean)
	local was, goal = walker.walk, whereAt(herd, walker.slot, now)
	local from = walker.from
	if from then
		walker.gone += seconds
		local studs = math.sqrt((goal.x - from.x) ^ 2 + (goal.z - from.z) ^ 2)
		local share = walker.gone / math.max(studs / PenWalk.SeatStuds, PenWalk.SeatSeconds)
		goal = PenWalkRules.between(from, goal, share)
		walker.from = if share < 1 then from else nil
	end
	walker.walk = goal
	hop(walker, seconds, near)
	play(herd, walker)
	if goal.moving or was.moving or walker.hop > 0 then
		place(herd, walker)
	end
end

-- Moves the herd on by `seconds`, up to `now`, the server's time.
function Herd.step(herd: Herd, seconds: number, now: number, pace: Pace)
	if not pace.walks then
		for _, walker in herd.walkers do
			halt(herd, walker)
		end
		return
	end
	herd.waited += seconds
	if herd.waited < pace.wait then
		return
	end
	local passed = if pace.wait > 0 then herd.waited else seconds
	herd.waited = 0
	local near = pace.wait < BeastLook.ViewCheckSeconds
	for _, walker in herd.walkers do
		stroll(herd, walker, passed, now, near)
	end
end

-- Adds the beasts of `herd` with a mutation to `found`.
function Herd.addMutants(herd: Herd, found: { WorldViews.PenMutant })
	for part, walker in herd.walkers do
		local mutation = textOf(part, "Mutation")
		if mutation then
			table.insert(found, {
				plot = herd.index,
				mutation = mutation,
				drawing = walker.drawing,
			})
		end
	end
end

-- Puts every drawing of `herd` back in the reserve.
function Herd.release(herd: Herd)
	for _, walker in herd.walkers do
		spare(walker)
	end
	table.clear(herd.walkers)
end

return Herd
