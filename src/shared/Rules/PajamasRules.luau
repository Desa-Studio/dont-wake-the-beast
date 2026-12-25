--!strict
-- PajamasRules: how the cap and the slippers of the pajamas fit a body, whatever its size, and how the tail of
-- the cap swings, and from where who wears them is best seen (spec 012, AL). A body has the axes of the game: its front is at -z. Lengths are studs, angles
-- are radians.

-- What a piece of hair takes up, from the middle of the head.
export type Box = { read middle: Vector3, read size: Vector3 }
-- How many times its size the cap is drawn, and how far over the middle of the head its own middle is.
export type Fit = { read scale: number, read up: number }
-- How far the tail is from where it hangs, about the x axis and about the z axis, and how fast it goes.
export type Swing = {
	read pitch: number,
	read roll: number,
	read pitchSpeed: number,
	read rollSpeed: number,
}

-- What stands on the ground `at` that far from the player, and how much room it takes round.
export type Block = { read at: Vector3, read radius: number }

-- The head the cap was drawn on, and how wide the cap is inside.
local DRAWN, INSIDE = 1.25, 1.5
-- A head outside these sizes is a costume of its own, and a cap would float or sink in it.
local HEAD_LEAST, HEAD_MOST = 0.5, 2.6
-- Over big hair the cap is this much larger at most, and this share of it higher.
local GROWN_MOST, RAISED_MOST = 1.35, 0.25
-- A foot outside these sizes, or this many times longer than wide, is no foot.
local FOOT_LEAST, FOOT_MOST, FOOT_LONG = 0.25, 2.2, 3
-- A slipper is never narrower than this share of its length, nor shorter than this one of its width.
local SLIPPER_WIDE, SLIPPER_LONG = 0.7, 0.8
-- The tail lags by this much for each stud per second, up to LAG_MOST, and never turns past TURN_MOST.
local LAG, LAG_MOST, TURN_MOST = 0.02, 0.45, 0.6
-- How hard it comes back, and how soon it calms down.
local STIFF, DAMP = 70, 6
-- The sums go in steps of this at most, and a frame counts for this at most.
local STEP, FRAME_MOST = 1 / 60, 0.1
-- How many sides the player may be seen from.
local SIDES = 16
-- Nothing takes the ground the player stands on, but for this.
local NEAREST = 0.5

local PajamasRules = {}

-- The tail of who stands.
PajamasRules.STILL = table.freeze({ pitch = 0, roll = 0, pitchSpeed = 0, rollSpeed = 0 }) :: Swing

local function isWithin(value: number, least: number, most: number): boolean
	return value >= least and value <= most
end

-- How the cap goes on a head of `head` studs over each `hair` it has; nil if it does not.
function PajamasRules.cap(head: Vector3, hairs: { Box }): Fit?
	local wide = math.max(head.X, head.Z)
	if not isWithin(wide, HEAD_LEAST, HEAD_MOST) or not isWithin(head.Y, HEAD_LEAST, HEAD_MOST) then
		return nil
	end
	local bare, top = wide / DRAWN, head.Y / 2
	local scale, raised = bare, 0
	for _, hair in hairs do
		local over = hair.middle.Y + hair.size.Y / 2 - top
		if over > 0 then
			-- What is behind falls out of the cap; a fringe would come through it.
			local round = math.max(hair.size.X, hair.size.Z - 2 * hair.middle.Z)
			scale = math.max(scale, math.min(round / INSIDE, bare * GROWN_MOST))
			raised = math.max(raised, math.min(over, 2 * RAISED_MOST * bare) - RAISED_MOST * bare)
		end
	end
	return { scale = scale, up = top - DRAWN / 2 * scale + raised }
end

-- How many times its size, along each axis, a slipper is drawn on a foot of `foot` studs; nil if it does not go.
function PajamasRules.slipper(foot: Vector3): Vector3?
	local wide, long = foot.X, foot.Z
	if
		not isWithin(wide, FOOT_LEAST, FOOT_MOST)
		or not isWithin(long, FOOT_LEAST, FOOT_MOST)
		or long > FOOT_LONG * wide
	then
		return nil
	end
	local x, z = math.max(wide, SLIPPER_WIDE * long), math.max(long, SLIPPER_LONG * wide)
	return Vector3.new(x, (x + z) / 2, z)
end

-- One axis of the tail, `seconds` later, on its way to `target`.
local function spring(at: number, speed: number, target: number, seconds: number): (number, number)
	local faster = speed + ((target - at) * STIFF - speed * DAMP) * seconds
	local now = at + faster * seconds
	if math.abs(now) > TURN_MOST then
		return math.clamp(now, -TURN_MOST, TURN_MOST), 0
	end
	return now, faster
end

local function lagOf(speed: number): number
	return math.clamp(speed * LAG, -LAG_MOST, LAG_MOST)
end

-- The tail of a head that goes at `velocity`, along its own axes, `seconds` after `before`: it stays behind.
function PajamasRules.swing(before: Swing, velocity: Vector3, seconds: number): Swing
	local pitch, roll = before.pitch, before.roll
	local pitchSpeed, rollSpeed = before.pitchSpeed, before.rollSpeed
	local toPitch, toRoll = lagOf(velocity.Z), lagOf(0 - velocity.X - velocity.Y)
	local left = math.min(seconds, FRAME_MOST)
	while left > 1e-6 do
		local step = math.min(left, STEP)
		pitch, pitchSpeed = spring(pitch, pitchSpeed, toPitch, step)
		roll, rollSpeed = spring(roll, rollSpeed, toRoll, step)
		left -= step
	end
	return { pitch = pitch, roll = roll, pitchSpeed = pitchSpeed, rollSpeed = rollSpeed }
end

-- How much room there is between `blocks` and the line that goes `reach` studs along `side`; under 0, one is
-- in the way.
local function roomOf(side: Vector3, reach: number, blocks: { Block }): number
	local room = math.huge
	for _, block in blocks do
		local along = math.clamp(side:Dot(block.at), 0, reach)
		local radius = math.min(block.radius, block.at.Magnitude - NEAREST)
		room = math.min(room, (block.at - side * along).Magnitude - radius)
	end
	return room
end

-- From which side a camera `reach` studs away sees the player with none of `blocks` before them: the nearest
-- to `ahead`, or the one with most room when there is none.
function PajamasRules.side(ahead: Vector3, reach: number, blocks: { Block }): Vector3
	local best, most = ahead, -math.huge
	for index = 0, SIDES - 1 do
		-- One way and the other, farther each time.
		local turns = math.ceil(index / 2) * (if index % 2 == 0 then 1 else -1)
		local side = CFrame.Angles(0, turns * 2 * math.pi / SIDES, 0) * ahead
		local room = roomOf(side, reach, blocks)
		if room >= 0 then
			return side
		elseif room > most then
			best, most = side, room
		end
	end
	return best
end

return PajamasRules
