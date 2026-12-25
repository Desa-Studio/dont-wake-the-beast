--!strict
-- Place: where the mother that runs after a player is drawn (Rules/GuardPoseRules), which is not quite where
-- the server has her: beside the player at the end, so that the camera sees her, but never through what is
-- solid there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local GuardPoseRules = require(ReplicatedStorage.Shared.Rules.GuardPoseRules)

-- `at` is where she is, on the ground, and `way` where she looks; `walked` is how far she went since her last
-- step. She is `aside` studs out to one side of the player, which is that of `out`.
export type Place = {
	at: Vector3,
	way: Vector3,
	walked: number,
	aside: number,
	out: Vector3,
}

-- One frame of one: her size, standing, where the server has her, where the player is, whether she runs and
-- whether she turns, and how much room there is for a box from a place in a direction, up to so far.
export type Frame = {
	read size: Vector3,
	read target: Vector3,
	read prey: Vector3?,
	read runs: boolean,
	read turns: boolean,
	read seconds: number,
	read roomOf: ((from: CFrame, size: Vector3, way: Vector3) -> number)?,
}

-- How fast she goes out to the side, in studs per second.
local ASIDE_SPEED = 20
-- The box that looks for what is solid beside her: how thick it is, how far over the ground and how tall.
local THICK, OVER, TALL = 1, 3, 3

local Place = {}

function Place.new(at: Vector3): Place
	return { at = at, way = Vector3.zAxis, walked = 0, aside = 0, out = Vector3.zero }
end

-- How far out of `middle`, on her way to `along`, she has room on the side of `out`, up to `wanted` studs.
local function roomFor(
	frame: Frame,
	middle: Vector3,
	along: Vector3,
	out: Vector3,
	wanted: number
): number
	local roomOf = frame.roomOf
	if roomOf == nil or wanted <= 0 then
		return wanted
	end
	local half = frame.size.X / 2
	local from = CFrame.lookAlong(middle + Vector3.new(0, OVER, 0), along)
	local free = roomOf(from, Vector3.new(THICK, TALL, frame.size.Z), out * (wanted + half))
	return math.clamp(free - half, 0, wanted)
end

-- Where she is drawn when the server has her at `frame.target`: as she gets near the player she comes out on
-- one side, the one that is towards the middle of the strip.
local function besides(place: Place, frame: Frame): Vector3
	local prey = frame.prey
	local apart = if prey then prey - frame.target else Vector3.zero
	local gap = apart.Magnitude
	if prey == nil or gap < 0.01 then
		return frame.target
	end
	local along = apart.Unit
	if place.aside <= 0 then
		-- She has no side yet.
		place.out = Vector3.new(if prey.X > 0 then -1 else 1, 0, 0)
	end
	local out = along:Cross(Vector3.yAxis)
	-- They may turn round and pass her: she stays on the side she was.
	out = if out:Dot(place.out) < 0 then -out else out
	place.out = out
	local behind = if frame.runs then GuardPoseRules.behind(gap, frame.size.Z) else gap
	local middle = prey - along * behind
	if frame.runs then
		local wanted = GuardPoseRules.aside(gap) * GuardPoseRules.sideFor(frame.size.X)
		wanted = roomFor(frame, middle, along, out, wanted)
		local most = ASIDE_SPEED * frame.seconds
		place.aside += math.clamp(wanted - place.aside, -most, most)
	end
	return middle + out * place.aside
end

-- Moves `place` on by a frame and turns it the way she goes, or to the player while she is still.
function Place.move(place: Place, frame: Frame)
	local target, before = besides(place, frame), place.at
	local at = before:Lerp(target, 1 - math.exp(-Look.Follow * frame.seconds))
	place.at = GuardPoseRules.keepClear(at, frame.prey, frame.size.Z)
	place.walked += (place.at - before).Magnitude
	local ahead = if frame.runs
		then target - before
		elseif frame.prey then frame.prey - before
		else Vector3.zero
	if ahead.Magnitude > 0.05 and frame.turns then
		local turned = place.way:Lerp(ahead.Unit, 1 - math.exp(-Look.Turn * frame.seconds))
		if turned.Magnitude > 0.05 then
			place.way = turned.Unit
		end
	end
end

return Place
