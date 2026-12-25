--!strict
-- GuardPoseRules: how the mother that runs after the player is shown (Config/GuardLook): how she wakes up,
-- when the camera looks back at her, how she comes out on one side as she gets near and how far her shadow
-- goes ahead of her.
local Look = require(script.Parent.Parent.Config.GuardLook)
local Guards = require(script.Parent.Parent.Config.Guards)
local WorldLayout = require(script.Parent.WorldLayout)

-- Lying asleep, lying with an eye open and standing.
export type Waking = "Asleep" | "Peek" | "Up"

-- Where she goes beside the player: they are at `prey`, she comes `along` that way, `behind` them, and goes
-- `out` to that side. Who asks in every frame fills the same one again.
export type Spot = {
	prey: Vector3,
	along: Vector3,
	out: Vector3,
	behind: number,
	size: Vector3,
}

-- A camera this near to her, in studs, is as good as inside her.
local SKIN = 1
-- How far round who walks into her she gives way when what is solid is behind her, and how much at a time,
-- in degrees: less than takes her to the other side of the narrowest rock.
local MOST_ROUND, ROUND_STEP = 30, 5
local FLAT = Vector3.new(1, 0, 1)

local GuardPoseRules = {}

local function smooth(share: number): number
	return share * share * (3 - 2 * share)
end

-- How she is `since` seconds after she started to wake up.
function GuardPoseRules.waking(since: number): Waking
	if since >= Look.Waking.UpAt then
		return "Up"
	end
	return if since >= Look.Waking.PeekAt then "Peek" else "Asleep"
end

-- How much the camera looks back at her then, from 0 to 1.
function GuardPoseRules.glance(since: number): number
	local glance = Look.Glance
	local passed = since - glance.From
	local left = glance.In + glance.Hold + glance.Out - passed
	return smooth(math.clamp(math.min(passed / glance.In, left / glance.Out), 0, 1))
end

-- How many times as big as it is a normal beast of `size`, standing, is drawn as a mother.
function GuardPoseRules.timesFor(size: Vector3): number
	local fits = math.min(Look.MostWide / size.X, Look.MostTall / size.Y, Look.MostLong / size.Z)
	return math.max(Look.LeastTimes, math.min(Look.Times, fits))
end

-- How far from the middle of one `tall` and `long` the camera looks back at her from.
function GuardPoseRules.glanceFrom(tall: number, long: number): number
	return long / 2 + math.max(Look.Glance.Room, tall * Look.Glance.RoomByTall)
end

-- How far out to one side she runs, from 0 to 1, `gap` studs behind them.
function GuardPoseRules.aside(gap: number): number
	local aside = Look.Aside
	return smooth(math.clamp((aside.From - gap) / (aside.From - aside.Full), 0, 1))
end

-- How many studs that is, all the way out, for one `wide`.
function GuardPoseRules.sideFor(wide: number): number
	return wide / 2 + Look.Aside.Room
end

-- How far behind them the middle of one `long` is shown, `gap` studs behind: nearer at the end, where the
-- camera sees her head.
function GuardPoseRules.behind(gap: number, long: number): number
	local near = Look.Near
	local share = smooth(math.clamp((near.From - gap) / (near.From - Guards.ReachStuds), 0, 1))
	return gap * (1 - near.Share * share) + share * math.max(0, long / 2 - near.Head)
end

-- Whether a circle of `radius` at `at` touches any of `solids`.
local function touches(at: Vector3, radius: number, solids: { WorldLayout.Zone }): boolean
	for _, zone in solids do
		local x = math.max(math.abs(at.X - zone.center.x) - zone.size.x / 2, 0)
		local z = math.max(math.abs(at.Z - zone.center.z) - zone.size.z / 2, 0)
		if x * x + z * z < radius * radius then
			return true
		end
	end
	return false
end

-- Whether one of `size` at `at` who looks `along` that way goes through any of `solids`.
local function isBlocked(
	at: Vector3,
	along: Vector3,
	size: Vector3,
	solids: { WorldLayout.Zone }
): boolean
	local radius = size.X / 2
	local reach = along * math.max(size.Z / 2 - radius, 0)
	return touches(at, radius, solids)
		or touches(at - reach, radius, solids)
		or touches(at + reach, radius, solids)
end

-- How far behind them one of `size` who is `aside` studs out goes when she wants to be `behind` studs behind:
-- beside them she may come level; any nearer to their line and she has to leave them clear.
function GuardPoseRules.clearBehind(behind: number, aside: number, size: Vector3): number
	local isBeside = aside >= size.X / 2 + Look.Aside.Gap
	return math.max(behind, if isBeside then 0 else size.Z * Look.ClearShare + 1)
end

-- How many studs out she goes in `spot`: `wanted`, or as many as `solids` leave. With no room at all, none:
-- right behind them.
function GuardPoseRules.fit(spot: Spot, wanted: number, solids: { WorldLayout.Zone }): number
	local aside = wanted
	while aside > 0 do
		local behind = GuardPoseRules.clearBehind(spot.behind, aside, spot.size)
		local at = spot.prey - spot.along * behind + spot.out * aside
		-- What she is about to go through counts too.
		local radius = spot.size.X / 2
		local front = at + spot.along * (math.max(spot.size.Z / 2 - radius, 0) + Look.Aside.Ahead)
		if
			not isBlocked(at, spot.along, spot.size, solids)
			and not touches(front, radius, solids)
		then
			return aside
		end
		aside -= 1
	end
	return 0
end

-- How many studs ahead of her front the shadow of one `long` studs long goes, `gap` studs behind them.
function GuardPoseRules.shadowAhead(gap: number, long: number): number
	local shadow = Look.Shadow
	local past = math.max(shadow.Ahead, gap + shadow.Past - long / 2)
	local share = math.clamp((shadow.From - gap) / (shadow.From - shadow.Full), 0, 1)
	return shadow.Ahead + (past - shadow.Ahead) * smooth(share)
end

-- `at`, or the nearest place to it from which one `long` studs long does not cover `prey`.
function GuardPoseRules.keepClear(at: Vector3, prey: Vector3?, long: number): Vector3
	local away = if prey then at - prey else Vector3.zero
	local least = long * Look.ClearShare + 1
	if prey == nil or away.Magnitude >= least or away.Magnitude < 0.01 then
		return at
	end
	return prey + away.Unit * least
end

-- `at`, where one of `size` who looks at `prey` gives way to them, or the nearest place to it, as far from
-- them, where she goes through none of `solids`; nil with none near.
function GuardPoseRules.roundTo(
	at: Vector3,
	prey: Vector3,
	size: Vector3,
	solids: { WorldLayout.Zone }
): Vector3?
	local away = at - prey
	for turn = 0, MOST_ROUND, ROUND_STEP do
		local cos, sin = math.cos(math.rad(turn)), math.sin(math.rad(turn))
		for side = -1, 1, 2 do
			local x = away.X * cos - away.Z * sin * side
			local off = Vector3.new(x, 0, away.X * sin * side + away.Z * cos)
			if not isBlocked(prey + off, -off.Unit, size, solids) then
				return prey + off
			end
		end
	end
	return nil
end

-- How see-through one of `size` at `at`, who looks `along` that way, is for `prey` with their camera at
-- `camera`: nearly all of her with the camera inside her, enough to see them while she stands between, and
-- nothing beside them.
function GuardPoseRules.coverOf(
	at: Vector3,
	along: Vector3,
	size: Vector3,
	prey: Vector3,
	camera: Vector3
): number
	local from = camera * FLAT
	local off = from - at
	local ahead = off:Dot(along)
	local across = (off - along * ahead).Magnitude
	if
		math.abs(ahead) < size.Z / 2 + SKIN
		and across < size.X / 2 + SKIN
		and camera.Y < size.Y + SKIN
	then
		return Look.Inside
	end
	local way = prey - from
	local square = way:Dot(way)
	local share = if square > 0 then math.clamp((at - from):Dot(way) / square, 0, 1) else 0
	local isBetween = (from + way * share - at).Magnitude < size.Z * Look.CoverShare
	return if isBetween then Look.Between else 0
end

return GuardPoseRules
