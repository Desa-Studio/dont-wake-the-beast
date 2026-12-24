--!strict
-- Soles: where the feet of a pose are, for the specs of the poses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pose = require(ReplicatedStorage.Shared.Types.Pose)

local Soles = {}

-- Where the sole of the leg `side` is from the hips of somebody who stands.
function Soles.of(pose: Pose.Pose, side: "Left" | "Right", legs: Pose.Legs): Vector3
	local turns = pose.turns
	local hip = if side == "Left" then turns.LeftHip else turns.RightHip
	local knee = if side == "Left" then turns.LeftKnee else turns.RightKnee
	local thigh, shin = Vector3.new(0, -legs.thigh, 0), Vector3.new(0, -legs.shin, 0)
	return turns.Root * (hip * (thigh + knee * shin))
end

-- How high over the ground the lower one is, below 0 through it.
function Soles.lowest(pose: Pose.Pose, legs: Pose.Legs): number
	local left, right = Soles.of(pose, "Left", legs), Soles.of(pose, "Right", legs)
	return math.min(left.Y, right.Y) + legs.thigh + legs.shin
end

return Soles
