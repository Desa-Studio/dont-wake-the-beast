--!strict
-- Herd: the drawings of the beasts of one pen, which stroll about it as Rules/PenWalkRules says
-- (decision D99). A drawing stands for the stand-in part of a beast (World/PenShow) and keeps its
-- place in the world when the pen changes: it walks on from where it is, never appears somewhere
-- else. Drawings no pen shows wait in a reserve all of them share.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local PenWalkRules = require(ReplicatedStorage.Shared.Rules.PenWalkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

-- One beast of a pen. `root` is the part that carries the pivot of a creature, nil for a drawing of
-- blocks. `slot` is the number of its stand-in, and `height` where the middle of its body is. `leg`
-- is nil until it first walks. `hop` is how much of a hop a drawing of blocks has done, from 0 to 1.
type Walker = {
	drawing: Model,
	root: BasePart?,
	species: string?,
	key: string,
	slot: number,
	height: number,
	walk: PenWalkRules.Walk,
	leg: PenWalkRules.Leg?,
	hop: number,
}

export type Herd = {
	index: number,
	parent: Instance,
	beastView: ClientContext.BeastViewController,
	walkers: { [BasePart]: Walker },
	-- Seconds since the herd last moved.
	waited: number,
}

-- How a herd moves: whether it strolls at all, and how long it waits from one move to the next.
export type Pace = { read walks: boolean, read wait: number }

local WALK, IDLE = "Walk", "Idle"
-- Where the spare drawings wait: too far from any camera to be animated.
local AWAY = CFrame.new(0, -10000, 0)

local Herd = {}

-- Drawings no pen shows, by what `keyOf` says of them, out of the world. `blocks` is whether they are
-- of blocks.
type Spares = { species: string?, blocks: boolean, drawings: { Model } }
local spares: { [string]: Spares } = {}

local function textOf(part: BasePart, name: string): string?
	local value = part:GetAttribute(name)
	return if type(value) == "string" then value else nil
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
function Herd.new(
	index: number,
	parent: Instance,
	beastView: ClientContext.BeastViewController
): Herd
	return {
		index = index,
		parent = parent,
		beastView = beastView,
		walkers = {},
		-- The far herds do not all move in the same frame.
		waited = BeastLook.ViewCheckSeconds * index / WorldConfig.PlotCount,
	}
end

-- Where the drawing of `walker` goes now.
local function placeOf(walker: Walker): CFrame
	local walk = walker.walk
	local up = PenWalk.HopStuds * math.sin(math.pi * walker.hop)
	return CFrame.new(walk.x, walker.height + up, walk.z) * CFrame.Angles(0, walk.heading, 0)
end

-- Puts the drawing of `walker` where it is now. Of a creature it moves the root alone: BeastView has
-- the rest follow in its next step, and moving every piece here too would cost as much again.
local function place(walker: Walker)
	local at = placeOf(walker)
	if walker.root then
		walker.root.CFrame = at
	else
		walker.drawing:PivotTo(at)
	end
end

local function spare(walker: Walker)
	walker.drawing.Parent = nil
	walker.drawing:PivotTo(AWAY)
	local kept = spares[walker.key]
	if kept == nil then
		kept = { species = walker.species, blocks = walker.root == nil, drawings = {} }
		spares[walker.key] = kept
	end
	table.insert(kept.drawings, walker.drawing)
end

-- Shows the drawing of `walker`, whole, where it is now: BeastView would have its pieces follow a frame
-- late.
local function show(herd: Herd, walker: Walker)
	walker.drawing:PivotTo(placeOf(walker))
	walker.drawing.Parent = herd.parent
end

-- Where the beast of `part` appears: on its stroll at `now`, or, without one, clear of the others.
local function birthplace(herd: Herd, part: BasePart, now: number?): PenWalkRules.Walk
	if now then
		return PenWalkRules.at(PenWalkRules.leg(herd.index, slotOf(part), now), now)
	end
	local taken: { WorldLayout.Point } = {}
	for _, walker in herd.walkers do
		table.insert(taken, { x = walker.walk.x, z = walker.walk.z })
	end
	local at, look = PenWalkRules.clearSpot(herd.index, taken), part.CFrame.LookVector
	return { x = at.x, z = at.z, heading = math.atan2(-look.X, -look.Z), moving = false }
end

-- A drawing of the beast `part` stands for, from the spares or new, that walks or rests.
local function drawingFor(herd: Herd, part: BasePart, key: string, moving: boolean): Model
	local clip = if moving then WALK else IDLE
	local kept = spares[key]
	local drawing = if kept then table.remove(kept.drawings) else nil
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

-- The beast `part` stands for: `match` gives it its slot and its height, as to one that changes
-- stand-in.
local function born(herd: Herd, part: BasePart, now: number?): Walker
	local walk, key = birthplace(herd, part, now), keyOf(herd, part)
	local drawing = drawingFor(herd, part, key, walk.moving)
	return {
		drawing = drawing,
		root = rootOf(herd, drawing),
		species = textOf(part, "Species"),
		key = key,
		slot = 0,
		height = 0,
		walk = walk,
		leg = nil,
		hop = 0,
	}
end

local function bySlot(a: Walker, b: Walker): boolean
	return a.slot < b.slot
end

-- Takes out of `herd` the beasts whose stand-in is not one of `parts` any more, by slot.
local function orphansOf(herd: Herd, parts: { [BasePart]: boolean }): { Walker }
	local orphans = {}
	for part, walker in herd.walkers do
		if not parts[part] then
			herd.walkers[part] = nil
			table.insert(orphans, walker)
		end
	end
	table.sort(orphans, bySlot)
	return orphans
end

-- Takes out of `orphans`, which go by slot, the first beast like that of `part` on its slot or after,
-- or nil: a sale only moves beasts to lower slots, so one from before is the beast that was sold.
local function adopt(herd: Herd, orphans: { Walker }, part: BasePart): Walker?
	local key, slot = keyOf(herd, part), slotOf(part)
	for at, walker in orphans do
		if walker.key == key and walker.slot >= slot then
			return table.remove(orphans, at)
		end
	end
	return nil
end

-- Throws away the spare blocks of the species that are drawn as their creature now.
local function clearBlocks(beastView: ClientContext.BeastViewController)
	for key, kept in spares do
		if kept.blocks and beastView.isCreature(kept.species) then
			for _, drawing in kept.drawings do
				drawing:Destroy()
			end
			spares[key] = nil
		end
	end
end

-- Has the beasts that wear blocks because the meshes of their creature had not arrived wear their
-- creature once it has, right where they are.
function Herd.refresh(herd: Herd)
	clearBlocks(herd.beastView)
	for part, walker in herd.walkers do
		if walker.root == nil and isCreature(herd, part) then
			walker.drawing:Destroy()
			walker.key, walker.hop = keyOf(herd, part), 0
			walker.drawing = drawingFor(herd, part, walker.key, walker.walk.moving)
			walker.root = rootOf(herd, walker.drawing)
			show(herd, walker)
		end
	end
end

-- Draws the beasts `stands` stand for. After a sale the server gives a new stand-in to every spot
-- whose beast changed: a beast that is still there, on another spot, keeps its drawing, which ends
-- the leg it was on before it takes those of its new spot. `now` is the server's time, or nil when
-- the herd does not walk.
function Herd.match(herd: Herd, stands: { Instance }, now: number?)
	local parts: { [BasePart]: boolean } = {}
	local fresh: { BasePart } = {}
	for _, part in stands do
		if part:IsA("BasePart") then
			parts[part] = true
			if herd.walkers[part] == nil then
				table.insert(fresh, part)
			end
		end
	end
	local orphans = orphansOf(herd, parts)
	table.sort(fresh, function(a: BasePart, b: BasePart): boolean
		return slotOf(a) < slotOf(b)
	end)
	-- Those that stay first, so that a new one knows where they all stand.
	for _, part in fresh do
		herd.walkers[part] = adopt(herd, orphans, part)
	end
	for _, part in fresh do
		local walker = herd.walkers[part] or born(herd, part, now)
		walker.slot, walker.height = slotOf(part), part.Position.Y
		show(herd, walker)
		herd.walkers[part] = walker
	end
	for _, walker in orphans do
		spare(walker)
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

-- Stops `walker` where it is.
local function halt(herd: Herd, walker: Walker)
	local walk = walker.walk
	if walk.moving or walker.hop > 0 then
		walker.walk = { x = walk.x, z = walk.z, heading = walk.heading, moving = false }
		walker.hop = 0
		herd.beastView.playDrawing(walker.drawing, IDLE)
		place(walker)
	end
end

-- The leg `walker` goes on with at `now`, when the one it was on, if any, is over. The slot a sale
-- gave it starts its legs a little later than the old one did: the leg in course there is nearly over
-- and ends where the beast came from, so it rests where it is until the next one.
local function nextLeg(herd: Herd, walker: Walker, now: number): PenWalkRules.Leg
	local leg, walk = PenWalkRules.leg(herd.index, walker.slot, now), walker.walk
	if walker.leg and now - leg.startsAt > PenWalk.LegSeconds / 2 then
		return {
			from = leg.from,
			to = { x = walk.x, z = walk.z },
			facing = leg.facing,
			startsAt = leg.startsAt,
			walkSeconds = 0,
		}
	end
	return leg
end

-- Moves `walker` on by `seconds`, up to `now`. One that rests costs nothing but the look at the clock.
local function stroll(herd: Herd, walker: Walker, seconds: number, now: number, near: boolean)
	local leg = walker.leg
	if leg == nil or now >= leg.startsAt + PenWalk.LegSeconds then
		leg = nextLeg(herd, walker, now)
		walker.leg = leg
	end
	assert(leg, "Herd: a beast that strolls has a leg")
	local was = walker.walk
	local there = was.x == leg.to.x and was.z == leg.to.z
	if there and not was.moving and walker.hop == 0 then
		return
	end
	walker.walk = PenWalkRules.advance(was, leg, seconds)
	hop(walker, seconds, near)
	place(walker)
	if walker.walk.moving ~= was.moving then
		herd.beastView.playDrawing(walker.drawing, if walker.walk.moving then WALK else IDLE)
	end
end

-- Moves the herd on by `seconds`, up to `now`, the server's time.
function Herd.step(herd: Herd, seconds: number, now: number, pace: Pace)
	if not pace.walks then
		for _, walker in herd.walkers do
			halt(herd, walker)
			walker.leg = nil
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

-- Puts every drawing of `herd` back in the reserve.
function Herd.release(herd: Herd)
	for _, walker in herd.walkers do
		spare(walker)
	end
	table.clear(herd.walkers)
end

return Herd
