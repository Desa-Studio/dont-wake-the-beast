--!strict
-- PoseRules: how a body is held while its player trains or pulls their cart (spec 005, decision D10),
-- from how far the gait has gone, how hard it is and how tired they are. It writes in the pose it is
-- given, which the caller reuses every frame.
local Movement = require(script.Parent.Parent.Config.Movement)
local Poses = require(script.Parent.Parent.Config.Poses)
local Pose = require(script.Parent.Parent.Types.Pose)
local GaitRules = require(script.Parent.GaitRules)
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
	-- How far to a side they rock what is in the cart to calm it, from -1 to 1.
	read rocking: number,
	read legs: Legs,
}

local RUN, TIRED, PULL = Poses.Run, Poses.Tired, Poses.Pull
local rad, mix = math.rad, GaitRules.mix
-- The hips take this share of the lean of the body, and the back the rest.
local HIP_SHARE = 0.4

local HANDLE: Pose.Hands = table.freeze({
	left = PULL.Handle * Vector3.new(-1, 1, 1),
	right = PULL.Handle,
})

local PoseRules = {}

-- A new pose of an avatar that stands straight. Every joint has its turn from the start: a pose that says
-- nothing of one, because the hands or the lips place it, leaves it at rest and never without any.
function PoseRules.straight(): Pose
	local rest = CFrame.identity
	return {
		turns = {
			Root = rest,
			Waist = rest,
			Neck = rest,
			LeftShoulder = rest,
			LeftElbow = rest,
			LeftWrist = rest,
			RightShoulder = rest,
			RightElbow = rest,
			RightWrist = rest,
			LeftHip = rest,
			LeftKnee = rest,
			LeftAnkle = rest,
			RightHip = rest,
			RightKnee = rest,
			RightAnkle = rest,
		},
		hands = nil,
		lips = false,
		body = 1,
		legs = 1,
		serial = 0,
	}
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

-- The steps per second of a runner.
function PoseRules.runCadence(effort: number, tired: number): number
	return mix(RUN.Cadence, effort) * (1 - TIRED.CadenceLoss * tired)
end

-- The steps per second of somebody who pulls `load` at `speed` studs per second.
function PoseRules.pullCadence(speed: number, load: number): number
	local stride = mix(PULL.Stride, load) + PULL.StridePerSpeed * speed
	return math.min(speed / stride, PULL.MaxCadence)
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
	local up = mix(RUN.Hop, effort) * step * step
	GaitRules.walk(pose, { phase = phase, gait = gait, legs = run.legs, hips = hips, up = up })
	local hunch = rad(TIRED.Hunch) * tired
	local turns = pose.turns
	turns.Waist = CFrame.Angles(-lean * (1 - HIP_SHARE) - hunch, twist * 1.5, sway / 2)
	-- Looking ahead whatever the body does, until the head is too heavy.
	local nod = rad(3) * math.sin(2 * phase)
	turns.Neck = CFrame.Angles(lean * 0.8 + hunch - rad(TIRED.Head) * tired + nod, -twist, -sway)
	local reach = rad(mix(RUN.ArmSwing, effort)) * (1 - TIRED.ArmLoss * tired)
	local elbow = rad(RUN.Elbow - TIRED.ElbowDrop * tired)
	local out = rad(RUN.ArmOut)
	local swing = reach * step
	GaitRules.pump(pose, -1, { swing = -swing, out = out, elbow = elbow - swing * 0.3 })
	GaitRules.pump(pose, 1, { swing = swing, out = out, elbow = elbow + swing * 0.3 })
	turns.LeftWrist, turns.RightWrist = CFrame.identity, CFrame.identity
	pose.hands, pose.body = nil, 1
end

-- Writes in `pose` somebody with both hands on the handle of their cart: bent forward and rocking from
-- leg to leg, more the heavier it is, and getting their breath back while they stand.
function PoseRules.pull(pose: Pose, pull: Pull)
	local moving, load, phase = pull.moving, pull.load, pull.phase
	local still = 1 - moving
	local step = math.sin(phase) * moving
	local breath = math.sin(pull.breath) * still
	local lean = rad(mix(PULL.Lean, load) * moving + PULL.RestLean * still)
	local rock = rad(mix(PULL.Rock, load)) * step + rad(PULL.CalmRock) * pull.rocking
	local gait = {
		swing = rad(mix(PULL.Swing, load)) * moving,
		flex = rad(PULL.Flex) * moving,
		bend = rad(mix(PULL.Crouch, load) * moving + PULL.Crouch[1] * still),
	}
	local hips = CFrame.Angles(-lean * HIP_SHARE, 0, rock)
	GaitRules.walk(pose, { phase = phase, gait = gait, legs = pull.legs, hips = hips, up = 0 })
	local turns = pose.turns
	local puff = rad(PULL.Breath) * breath
	turns.Waist = CFrame.Angles(-lean * (1 - HIP_SHARE) + puff, rock, rock / 2)
	local hang = rad(PULL.RestHead) * still
	turns.Neck = CFrame.Angles(lean * 0.75 - hang + puff / 2, -rock, -rock)
	turns.LeftShoulder, turns.LeftElbow, turns.LeftWrist =
		CFrame.identity, CFrame.identity, CFrame.identity
	turns.RightShoulder, turns.RightElbow, turns.RightWrist =
		CFrame.identity, CFrame.identity, CFrame.identity
	pose.hands, pose.body = HANDLE, 1
end

return PoseRules
