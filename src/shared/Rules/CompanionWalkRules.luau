--!strict
-- CompanionWalkRules: where the companion of a player walks and what it does there (spec 007, M1). It
-- stands until its player is some way off and then goes with them: it closes the distance little by little,
-- gets to the side of them it is nearer to, where the camera behind them sees it, and never lets them
-- through it. The ground of the whole map is flat, so all of this is on it.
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

-- Which way from a player who faces along `heading` one side of their back is: that of `side`, 1 or -1.
local function sideOf(heading: number, side: number): number
	return heading + math.pi - side * SIDE
end

-- The turn that takes a companion which is along `way` from a player who goes along `heading` to the
-- nearer side of them.
local function turnToSide(way: number, heading: number): number
	local left = turnBetween(way, sideOf(heading, 1))
	local right = turnBetween(way, sideOf(heading, -1))
	return if math.abs(left) <= math.abs(right) then left else right
end

-- The companion of `owner` standing in its place behind them, facing as they do.
function CompanionWalkRules.behind(owner: Owner): Walk
	local way = sideOf(owner.heading, 1)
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

-- Where `walk` goes in `seconds`, with its player at `owner` going along `course`.
local function trail(walk: Walk, owner: Owner, course: Point, seconds: number): (Point, boolean)
	local dx, dz = walk.x - owner.x, walk.z - owner.z
	local studs = lengthOf(dx, dz)
	local isGoing = lengthOf(course.x, course.z) > Config.StillStuds
	local isOff = studs > Config.StartStuds or studs < NEAR
	if not isOff and not (walk.moving and (isGoing or math.abs(studs - FOLLOW) > THERE)) then
		return walk, false
	end
	if isGoing then
		-- It goes as they do, so that its place beside them holds at any speed.
		dx += course.x * seconds
		dz += course.z * seconds
		studs = lengthOf(dx, dz)
	end
	local way = if studs > 1e-3 then math.atan2(-dx, -dz) else sideOf(owner.heading, 1)
	if isGoing then
		local turn = turnToSide(way, math.atan2(-course.x, -course.z))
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

-- The stride of a companion `tall` studs tall that is `doing` something at `speed`: how many times faster
-- than it was made its clip goes, so that its feet do not slide, and how many times longer and higher than
-- one stride it leaps, for what legs that still look like legs do not cover.
function CompanionWalkRules.gait(doing: Doing, speed: number, tall: number): (number, number)
	local stride = if doing == "Run"
		then Config.RunStride
		elseif doing == "Walk" then Config.WalkStride
		else nil
	if stride == nil then
		return 1, 1
	end
	local wanted = speed / (tall * stride)
	return math.clamp(wanted, Config.PaceLeast, Config.PaceMost),
		math.clamp(wanted / Config.PaceMost, 1, Config.LeapMost)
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
