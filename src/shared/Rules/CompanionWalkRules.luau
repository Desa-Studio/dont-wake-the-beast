--!strict
-- CompanionWalkRules: where the companion of a player walks and what it does there (spec 007, M1). It is as
-- if on a loose rope: it stands until its player is some way off, closes the distance little by little,
-- goes round to its side of their back as they walk and never lets them through it. The ground of the
-- whole map is flat, so all of this is on it.
local Config = require(script.Parent.Parent.Config.Companions)

export type Point = { read x: number, read z: number }

-- Where a player is and which way they face: their front is that of CFrame.Angles(0, heading, 0).
export type Owner = { read x: number, read z: number, read heading: number }

export type Doing = "Run" | "Walk" | "Idle" | "Sit" | "Sleep"

export type Walk = {
	read x: number,
	read z: number,
	read heading: number,
	-- Studs per second, evened out.
	read speed: number,
	read moving: boolean,
	-- How long it has stood.
	read still: number,
	-- Where its player was, and how fast they went along each axis, evened out.
	read owner: Point,
	read course: Point,
}

local FOLLOW, NEAR, LEASH = Config.FollowStuds, Config.NearStuds, Config.LeashStuds
local SIDE, ORBIT_MOST = math.rad(Config.SideDegrees), math.rad(Config.OrbitMost)
-- Nearer than this to where it goes, it is there.
local THERE = 0.08

local CompanionWalkRules = {}

-- The turn from heading `from` to heading `to`, the short way round, in radians.
local function turnBetween(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

-- The share of what is left that a change of `rate` per second does in `seconds`.
local function shareOf(rate: number, seconds: number): number
	return 1 - math.exp(-rate * seconds)
end

local function lengthOf(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

-- Which way from a player who goes or faces along `heading` its companion walks: to one side of their back.
local function sideOf(heading: number): number
	return heading + math.pi - SIDE
end

-- The companion of `owner` standing in its place behind them, facing as they do.
function CompanionWalkRules.behind(owner: Owner): Walk
	local way = sideOf(owner.heading)
	return {
		x = owner.x - math.sin(way) * FOLLOW,
		z = owner.z - math.cos(way) * FOLLOW,
		heading = owner.heading,
		speed = 0,
		moving = false,
		still = 0,
		owner = { x = owner.x, z = owner.z },
		course = { x = 0, z = 0 },
	}
end

-- Where on its rope `walk` goes in `seconds`, with its player at `owner` going along `course`.
local function trail(walk: Walk, owner: Owner, course: Point, seconds: number): (Point, boolean)
	local dx, dz = walk.x - owner.x, walk.z - owner.z
	local studs = lengthOf(dx, dz)
	local isGoing = lengthOf(course.x, course.z) > Config.StillStuds
	local isOff = studs > Config.StartStuds or studs < NEAR
	if not isOff and not (walk.moving and (isGoing or math.abs(studs - FOLLOW) > THERE)) then
		return walk, false
	end
	local way = if studs > 1e-3 then math.atan2(-dx, -dz) else sideOf(owner.heading)
	if isGoing then
		local turn = turnBetween(way, sideOf(math.atan2(-course.x, -course.z)))
		way += math.clamp(turn * Config.OrbitRate, -ORBIT_MOST, ORBIT_MOST) * seconds
	end
	studs += (FOLLOW - studs) * shareOf(Config.FollowRate, seconds)
	studs = math.clamp(studs, NEAR, LEASH)
	return { x = owner.x - math.sin(way) * studs, z = owner.z - math.cos(way) * studs }, true
end

-- Where `walk` goes in `seconds` on its way to `bed`.
local function toBed(walk: Walk, bed: Point, seconds: number): (Point, boolean)
	local dx, dz = bed.x - walk.x, bed.z - walk.z
	if lengthOf(dx, dz) < THERE then
		return walk, false
	end
	local share = shareOf(Config.FollowRate / 2, seconds)
	return { x = walk.x + dx * share, z = walk.z + dz * share }, true
end

-- The companion `walk` after `seconds`, with its player at `owner`: on its way to `bed` if there is one, or
-- after them. One whose player was moved far away is in its place there at once.
function CompanionWalkRules.step(walk: Walk, owner: Owner, seconds: number, bed: Point?): Walk
	local wentX, wentZ = owner.x - walk.owner.x, owner.z - walk.owner.z
	if seconds <= 0 or lengthOf(wentX, wentZ) > Config.JumpStuds then
		return if seconds <= 0 then walk else CompanionWalkRules.behind(owner)
	end
	local pace = shareOf(Config.PaceRate, seconds)
	local was = walk.course
	local course: Point = {
		x = was.x + (wentX / seconds - was.x) * pace,
		z = was.z + (wentZ / seconds - was.z) * pace,
	}
	local to: Point, moving: boolean
	if bed then
		to, moving = toBed(walk, bed, seconds)
	else
		to, moving = trail(walk, owner, course, seconds)
	end
	local dx, dz = to.x - walk.x, to.z - walk.z
	local speed = lengthOf(dx, dz) / seconds
	-- It looks where it goes and, standing, at its player.
	local facing = if speed > Config.StillStuds
		then math.atan2(-dx, -dz)
		else math.atan2(to.x - owner.x, to.z - owner.z)
	return {
		x = to.x,
		z = to.z,
		heading = walk.heading
			+ turnBetween(walk.heading, facing) * shareOf(Config.TurnRate, seconds),
		speed = walk.speed + (speed - walk.speed) * pace,
		moving = moving,
		still = if moving then 0 else walk.still + seconds,
		owner = { x = owner.x, z = owner.z },
		course = course,
	}
end

-- What the companion `walk` does; `hasBed` is whether it goes to sleep.
function CompanionWalkRules.doing(walk: Walk, hasBed: boolean): Doing
	if walk.moving then
		return if walk.speed >= Config.RunStuds then "Run" else "Walk"
	elseif hasBed then
		return "Sleep"
	end
	return if walk.still >= Config.SitSeconds then "Sit" else "Idle"
end

-- How high a companion is `seconds` into `jumps` jumps of joy, one after another.
function CompanionWalkRules.joy(seconds: number, jumps: number): number
	local at = seconds / Config.JoySeconds
	if at <= 0 or at >= jumps then
		return 0
	end
	local share = at % 1
	return Config.JoyStuds * 4 * share * (1 - share)
end

return CompanionWalkRules
