--!strict
-- PoseRules: how a body is held while its player trains or pulls their cart (spec 005, decision D10),
-- from how far the gait has gone, how hard it is and how tired they are. It writes in the pose it is
-- given, which the caller reuses every frame.
local Movement = require(script.Parent.Parent.Config.Movement)
local Poses = require(script.Parent.Parent.Config.Poses)
local Pose = require(script.Parent.Parent.Types.Pose)
local LimbRules = require(script.Parent.LimbRules)
local MovementRules = require(script.Parent.MovementRules)

type Pose = Pose.Pose
type Legs = Pose.Legs

-- A runner: `phase` in radians of a whole step of both legs, `effort` and `tired` from 0 to 1.
export type Run = {
	read phase: number,
	read effort: number,
	read tired: number,
	read legs: Legs,
}

-- A player at the handle of their cart: `moving` goes from 0, at rest, to 1, walking; `load` from an
-- empty cart to the heaviest one; `breath` in radians.
export type Pull = {
	read phase: number,
	read breath: number,
	read moving: number,
	read load: number,
	read legs: Legs,
}

-- How a leg goes round: how far it swings each way, how much its knee folds on the way forward and how
-- bent it is all the time.
type Gait = { read swing: number, read flex: number, read bend: number }

type LegJoints = {
	read hip: Pose.JointName,
	read knee: Pose.JointName,
	read ankle: Pose.JointName,
}

local RUN, TIRED, PULL = Poses.Run, Poses.Tired, Poses.Pull
local rad = math.rad
-- The sway of a tired runner takes two whole steps: a phase goes round after them.
local ROUND = 4 * math.pi
-- When, in its way forward, a knee folds the most, and how sharply.
local FOLD_AT, FOLD_SHARP = 0.45, 1.4
-- How much of its turn a foot takes back: nearly all while it is on the ground, little in the air.
local FLAT, LOOSE = 0.85, 0.25
-- The hips take this share of the lean of the body, and the back the rest.
local HIP_SHARE = 0.4

local LEFT_LEG: LegJoints = { hip = "LeftHip", knee = "LeftKnee", ankle = "LeftAnkle" }
local RIGHT_LEG: LegJoints = { hip = "RightHip", knee = "RightKnee", ankle = "RightAnkle" }
local HANDLE: Pose.Hands = table.freeze({
	left = PULL.Handle * Vector3.new(-1, 1, 1),
	right = PULL.Handle,
})

local PoseRules = {}

local function mix(range: Poses.Range, at: number): number
	return range[1] + (range[2] - range[1]) * at
end

-- A new pose of an avatar that stands straight.
function PoseRules.straight(): Pose
	return { turns = {}, hands = nil, legs = 1 }
end

-- How hard a player with `speed` runs on their treadmill, from 0 for a new one towards 1.
function PoseRules.effort(speed: number): number
	return (MovementRules.speedFactor(speed) - 1) / (Movement.MaxFactor - 1)
end

-- How much `weight` is for a player with `speed`, from 0 to 1, the most it can slow them down.
function PoseRules.load(speed: number, weight: number): number
	return (1 - MovementRules.loadFactor(speed, weight)) / (1 - Movement.MinFactor)
end

-- How tired somebody is who has run for `seconds`, from 0 to 1: once spent, they get their breath back
-- for a moment every WindEvery seconds.
function PoseRules.tired(seconds: number): number
	local spent = math.clamp((seconds - TIRED.From) / (TIRED.Full - TIRED.From), 0, 1)
	local since = (seconds - TIRED.Full) % TIRED.WindEvery - (TIRED.WindEvery - TIRED.WindSeconds)
	if seconds < TIRED.Full or since < 0 then
		return spent
	end
	return 1 - math.sin(math.pi * since / TIRED.WindSeconds)
end

-- `phase` once `seconds` have gone by at `cadence` steps per second.
function PoseRules.advance(phase: number, cadence: number, seconds: number): number
	return (phase + 2 * math.pi * cadence * seconds) % ROUND
end

-- The steps per second of a runner.
function PoseRules.runCadence(effort: number, tired: number): number
	return mix(RUN.Cadence, effort) * (1 - TIRED.CadenceLoss * tired)
end

-- The steps per second of somebody who pulls `load` at `speed` studs per second.
function PoseRules.pullCadence(speed: number, load: number): number
	local stride = mix(PULL.Stride, load) + PULL.StridePerSpeed * speed
	return math.min(speed / stride, PULL.MaxCadence)
end

-- Turns the joints of the leg `hip`, `knee` and `ankle` as `gait` has them at `phase`, whatever the
-- hips of the body do. Returns how deep its sole is.
local function swingLeg(
	pose: Pose,
	joints: LegJoints,
	phase: number,
	gait: Gait,
	legs: Legs
): number
	local forward = math.max(0, math.cos(phase + FOLD_AT)) ^ FOLD_SHARP
	local hip = gait.swing * math.sin(phase) + gait.bend
	local knee = -(gait.flex * forward + 2 * gait.bend)
	local turns = pose.turns
	turns[joints.hip] = turns.Root.Rotation:Inverse() * CFrame.Angles(hip, 0, 0)
	turns[joints.knee] = CFrame.Angles(knee, 0, 0)
	local flat = FLAT + (LOOSE - FLAT) * forward
	turns[joints.ankle] = CFrame.Angles(-flat * (hip + knee), 0, 0)
	return LimbRules.depth(legs, hip, knee)
end

-- Moves both legs as `gait` at `phase` and puts the body, turned `hips`, as high as the leg that reaches
-- deeper holds it, and `up` studs more.
local function walk(pose: Pose, phase: number, gait: Gait, legs: Legs, hips: CFrame, up: number)
	pose.turns.Root = hips
	local left = swingLeg(pose, LEFT_LEG, phase, gait, legs)
	local right = swingLeg(pose, RIGHT_LEG, phase + math.pi, gait, legs)
	local drop = legs.thigh + legs.shin - math.max(left, right)
	pose.turns.Root = CFrame.new(0, up - drop, 0) * hips
	pose.legs = 1
end

-- Has the arm of `side`, -1 for the left one, pump: `swing` forward, with its elbow bent.
local function pump(pose: Pose, side: number, swing: number, out: number, elbow: number)
	local shoulder = CFrame.Angles(swing, 0, 0) * CFrame.Angles(0, side * out, side * out)
	local bend = CFrame.Angles(elbow, 0, 0)
	if side < 0 then
		pose.turns.LeftShoulder, pose.turns.LeftElbow = shoulder, bend
	else
		pose.turns.RightShoulder, pose.turns.RightElbow = shoulder, bend
	end
end

-- Writes in `pose` a run in place: faster legs, a deeper lean and arms that pump more with the effort,
-- and a hunched back, a hanging head and loose arms once tired.
function PoseRules.run(pose: Pose, run: Run)
	local effort, tired, phase = run.effort, run.tired, run.phase
	local step = math.sin(phase)
	local lean = rad(mix(RUN.Lean, effort))
	local sway = rad(TIRED.Sway) * tired * math.sin(phase / 2)
	local twist = rad(RUN.Twist) * step
	local gait = {
		swing = rad(mix(RUN.Swing, effort)),
		flex = rad(mix(RUN.Flex, effort)),
		bend = rad(6),
	}
	local hips = CFrame.Angles(-lean * HIP_SHARE, -twist / 2, sway)
	walk(pose, phase, gait, run.legs, hips, mix(RUN.Hop, effort) * step * step)
	local hunch = rad(TIRED.Hunch) * tired
	local turns = pose.turns
	turns.Waist = CFrame.Angles(-lean * (1 - HIP_SHARE) - hunch, twist * 1.5, sway / 2)
	-- Looking ahead whatever the body does, until the head is too heavy.
	local nod = rad(3) * math.sin(2 * phase)
	turns.Neck = CFrame.Angles(lean * 0.8 + hunch - rad(TIRED.Head) * tired + nod, -twist, -sway)
	local reach = rad(mix(RUN.ArmSwing, effort)) * (1 - TIRED.ArmLoss * tired)
	local elbow = rad(RUN.Elbow - TIRED.ElbowDrop * tired)
	local out = rad(RUN.ArmOut)
	pump(pose, -1, -reach * step, out, elbow - reach * step * 0.3)
	pump(pose, 1, reach * step, out, elbow + reach * step * 0.3)
	turns.LeftWrist, turns.RightWrist = CFrame.identity, CFrame.identity
	pose.hands = nil
end

-- Writes in `pose` somebody with both hands on the handle of their cart: bent forward and rocking from
-- leg to leg, more the heavier it is, and getting their breath back while they stand.
function PoseRules.pull(pose: Pose, pull: Pull)
	local moving, load, phase = pull.moving, pull.load, pull.phase
	local still = 1 - moving
	local step = math.sin(phase) * moving
	local breath = math.sin(pull.breath) * still
	local lean = rad(mix(PULL.Lean, load) * moving + PULL.RestLean * still)
	local rock = rad(mix(PULL.Rock, load)) * step
	local gait = {
		swing = rad(mix(PULL.Swing, load)) * moving,
		flex = rad(PULL.Flex) * moving,
		bend = rad(mix(PULL.Crouch, load) * moving + PULL.Crouch[1] * still),
	}
	walk(pose, phase, gait, pull.legs, CFrame.Angles(-lean * HIP_SHARE, 0, rock), 0)
	local turns = pose.turns
	local puff = rad(PULL.Breath) * breath
	turns.Waist = CFrame.Angles(-lean * (1 - HIP_SHARE) + puff, rock, rock / 2)
	local hang = rad(PULL.RestHead) * still
	turns.Neck = CFrame.Angles(lean * 0.75 - hang + puff / 2, -rock, -rock)
	turns.LeftShoulder, turns.LeftElbow, turns.LeftWrist =
		CFrame.identity, CFrame.identity, CFrame.identity
	turns.RightShoulder, turns.RightElbow, turns.RightWrist =
		CFrame.identity, CFrame.identity, CFrame.identity
	pose.hands = HANDLE
end

return PoseRules
