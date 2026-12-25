--!strict
-- Place: where the mother that runs after a player is drawn (Rules/GuardPoseRules), which is not quite where
-- the server has her: beside the player at the end, so that the camera sees her, but never through what is
-- solid there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local GuardPoseRules = require(ReplicatedStorage.Shared.Rules.GuardPoseRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Solids = require(script.Parent.Solids)

-- `at` is where she is, on the ground, and `way` where she looks; `walked` is how far she went since her last
-- step. She is `aside` studs out to one side of the player, which is that of `out`.
export type Place = {
	at: Vector3,
	way: Vector3,
	walked: number,
	aside: number,
	out: Vector3,
	-- What is solid around, as it was last seen, and how long ago.
	solids: { WorldLayout.Zone },
	seen: number,
	-- Where the player was in the last frame she ran.
	prey: Vector3?,
	-- What the rules are asked with, filled again in every frame.
	read spot: GuardPoseRules.Spot,
}

-- One frame of one: her size, standing, where the server has her, where the player is, and whether she runs
-- and whether she turns. Who moves her fills the same one again in every frame.
export type Frame = {
	size: Vector3,
	target: Vector3,
	prey: Vector3?,
	runs: boolean,
	turns: boolean,
	seconds: number,
}

-- How fast she goes out to the side and comes back in, in studs per second.
local OUT_SPEED, IN_SPEED = 20, 40
-- As near as this to the line behind the player she may still go out on the other side, in studs.
local CHANGE_STUDS = 1
-- A player who moves more than this in one frame did not run there, in studs.
local MOST_STUDS = 12
-- How often she looks at what is solid around, in seconds.
local LOOK_SECONDS = 0.25

local Place = {}

function Place.new(at: Vector3): Place
	return {
		at = at,
		way = Vector3.zAxis,
		walked = 0,
		aside = 0,
		out = Vector3.zero,
		solids = {},
		seen = math.huge,
		prey = nil,
		spot = {
			prey = at,
			along = Vector3.zAxis,
			out = Vector3.xAxis,
			behind = 0,
			size = Vector3.one,
		},
	}
end

-- What is solid around `prey`.
local function solidsOf(place: Place, prey: Vector3, seconds: number): { WorldLayout.Zone }
	place.seen += seconds
	if place.seen >= LOOK_SECONDS then
		place.solids, place.seen = Solids.near(prey), 0
	end
	return place.solids
end

-- How many of the `wanted` studs she may go out on the side of `out`.
local function fitOn(place: Place, out: Vector3, wanted: number): number
	place.spot.out = out
	return GuardPoseRules.fit(place.spot, wanted, place.solids)
end

-- Where she is drawn when the server has her at `frame.target`: as she gets near the player she comes out on
-- one side, the one that is towards the middle of the strip or, with something solid there, the other. Sitting
-- she stays where she was.
local function besides(place: Place, frame: Frame): Vector3
	if not frame.runs then
		return place.at
	end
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
	solidsOf(place, prey, frame.seconds)
	local size, spot = frame.size, place.spot
	local wanted = GuardPoseRules.aside(gap) * GuardPoseRules.sideFor(size.X)
	local behind = GuardPoseRules.behind(gap, size.Z)
	spot.prey, spot.along, spot.behind, spot.size = prey, along, behind, size
	local free = fitOn(place, out, wanted)
	if free < wanted and place.aside <= CHANGE_STUDS then
		local other = fitOn(place, -out, wanted)
		if other > free then
			free, out = other, -out
			place.out = out
		end
	end
	place.aside += math.clamp(
		free - place.aside,
		-IN_SPEED * frame.seconds,
		OUT_SPEED * frame.seconds
	)
	return prey - along * GuardPoseRules.clearBehind(behind, place.aside, size) + out * place.aside
end

-- Has her, who does not run, give way to the player who walks into her: straight away from them, round what
-- is solid there or, with nowhere to go, not at all.
local function giveWay(place: Place, frame: Frame)
	local prey = frame.prey
	local clear = GuardPoseRules.keepClear(place.at, prey, frame.size.Z)
	if prey == nil or clear == place.at then
		return
	end
	local solids = solidsOf(place, prey, frame.seconds)
	local free = GuardPoseRules.roundTo(clear, prey, frame.size, solids)
	if free then
		local isStraight = (free - clear).Magnitude < 0.01
		local share = if isStraight then 1 else 1 - math.exp(-Look.Follow * frame.seconds)
		place.at = place.at:Lerp(free, share)
	end
end

-- Moves `place` on by a frame and turns it the way she goes, or to the player while she is still.
function Place.move(place: Place, frame: Frame)
	local target, before = besides(place, frame), place.at
	local prey = if frame.runs then frame.prey else nil
	-- She glides to her place beside them, which goes with them: after a fast one she would lag behind.
	local moved = if prey and place.prey then prey - place.prey else Vector3.zero
	if moved.Magnitude > MOST_STUDS then
		-- They appeared somewhere else.
		moved = Vector3.zero
	end
	place.prey = prey
	place.at = (before + moved):Lerp(target, 1 - math.exp(-Look.Follow * frame.seconds))
	if not frame.runs then
		giveWay(place, frame)
	end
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
