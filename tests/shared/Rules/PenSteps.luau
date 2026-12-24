--!strict
-- PenSteps: how much two beasts of a pen are inside each other, for the specs of their places and of
-- their stroll (spec 005, C08).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local PenLayoutRules = require(ReplicatedStorage.Shared.Rules.PenLayoutRules)
local PenWalkRules = require(ReplicatedStorage.Shared.Rules.PenWalkRules)

type Body = PenLayoutRules.Body

-- A rectangle on the ground: its middle, the unit vector along it, and half its width and its length.
type Turned = { x: number, z: number, ax: number, az: number, wide: number, long: number }

local PenSteps = {}

local SPECIES = { "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic" }

-- The room of a creature of `species`, standing or asleep, `scale` times its size.
function PenSteps.bodyOf(slot: number, species: string, scale: number): Body
	local creature = Creatures[species]
	local wide, ahead, behind = 0, 0, 0
	for _, box in
		{
			{ at = creature.FarStandOffset, size = creature.FarStandSize },
			{ at = creature.FarSleepOffset, size = creature.FarSleepSize },
		}
	do
		wide = math.max(wide, math.abs(box.at.X) + box.size.X / 2)
		ahead = math.max(ahead, box.size.Z / 2 - box.at.Z)
		behind = math.max(behind, box.size.Z / 2 + box.at.Z)
	end
	return {
		slot = slot,
		wide = 2 * wide * scale,
		long = (ahead + behind) * scale,
		back = (behind - ahead) / 2 * scale,
	}
end

-- `count` beasts of any species of Meadow and any size, on slots from 1 on.
function PenSteps.herd(random: Random, count: number): { Body }
	local bodies: { Body } = {}
	for slot = 1, count do
		local species = SPECIES[random:NextInteger(1, #SPECIES)]
		local scale = ({ 0.8, 1, 1, 1.25 })[random:NextInteger(1, 4)]
		table.insert(bodies, PenSteps.bodyOf(slot, species, scale))
	end
	return bodies
end

local function turned(body: Body, walk: PenWalkRules.Walk, scale: number): Turned
	local ax, az = math.sin(walk.heading), math.cos(walk.heading)
	local back = body.back * scale
	return {
		x = walk.x + ax * back,
		z = walk.z + az * back,
		ax = ax,
		az = az,
		wide = body.wide * scale / 2,
		long = body.long * scale / 2,
	}
end

-- How far `shape` reaches from its middle along the unit vector (x, z).
local function reach(shape: Turned, x: number, z: number): number
	return shape.long * math.abs(shape.ax * x + shape.az * z)
		+ shape.wide * math.abs(shape.az * x - shape.ax * z)
end

-- How far `a` is inside `b`; less than 0 when they are apart.
local function inside(a: Turned, b: Turned): number
	local least = math.huge
	for _, axis in { { a.ax, a.az }, { a.az, -a.ax }, { b.ax, b.az }, { b.az, -b.ax } } do
		local x, z = axis[1], axis[2]
		local between = math.abs((b.x - a.x) * x + (b.z - a.z) * z)
		least = math.min(least, reach(a, x, z) + reach(b, x, z) - between)
	end
	return least
end

-- How far the two of `bodies` that are most inside each other are at `now`, in `layout`.
function PenSteps.deepest(layout: PenLayoutRules.Layout, bodies: { Body }, now: number): number
	local shapes: { Turned } = {}
	for _, body in bodies do
		local walk = PenWalkRules.at(layout, body.slot, now)
		table.insert(shapes, turned(body, walk, layout.scale))
	end
	local most = -math.huge
	for at, shape in shapes do
		for other = 1, at - 1 do
			most = math.max(most, inside(shape, shapes[other]))
		end
	end
	return most
end

-- How far out of the rectangle of `size` round `center` any of `bodies` reaches at `now`.
function PenSteps.farthestOut(
	layout: PenLayoutRules.Layout,
	bodies: { Body },
	now: number,
	center: { read x: number, read z: number },
	size: { read x: number, read z: number }
): number
	local most = -math.huge
	for _, body in bodies do
		local shape = turned(body, PenWalkRules.at(layout, body.slot, now), layout.scale)
		most = math.max(
			most,
			math.abs(shape.x - center.x) + reach(shape, 1, 0) - size.x / 2,
			math.abs(shape.z - center.z) + reach(shape, 0, 1) - size.z / 2
		)
	end
	return most
end

return PenSteps
