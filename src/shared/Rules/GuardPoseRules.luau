--!strict
-- GuardPoseRules: how the mother that runs after the player is shown (Config/GuardLook): how she wakes up,
-- when the camera looks back at her, how she comes out on one side as she gets near and how far her shadow
-- goes ahead of her.
local Look = require(script.Parent.Parent.Config.GuardLook)
local Guards = require(script.Parent.Parent.Config.Guards)

-- Lying asleep, lying with an eye open and standing.
export type Waking = "Asleep" | "Peek" | "Up"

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

-- Whether one at `at`, `long` studs long, covers `prey` for a camera at `camera`: beside them she does not.
function GuardPoseRules.isBetween(
	at: Vector3,
	prey: Vector3,
	camera: Vector3,
	long: number
): boolean
	local from = camera * FLAT
	local way = prey - from
	local square = way:Dot(way)
	local share = if square > 0 then math.clamp((at - from):Dot(way) / square, 0, 1) else 0
	return (from + way * share - at).Magnitude < long * Look.CoverShare
end

return GuardPoseRules
