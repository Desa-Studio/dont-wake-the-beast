--!strict
-- LimbRules: the sums of an arm and of a leg: how the joints of an arm turn for its hand to be at a
-- place, and how deep a leg reaches under its hip. Lengths in studs, angles in radians.
local Pose = require(script.Parent.Parent.Types.Pose)

-- An arm hanging straight down: from its shoulder joint to its elbow joint, and from there to the middle
-- of its hand. An arm of one piece has no `lower`.
export type Arm = { read upper: Vector3, read lower: Vector3? }

-- How the shoulder and the elbow turn.
export type Reach = { read shoulder: CFrame, read elbow: CFrame }

-- What an arm that reaches keeps bent, so that its elbow never locks backwards.
local SLACK = 0.02
local TINY = 1e-4

local LimbRules = {}

-- The turn whose Y axis is `along` and whose Z axis is as close to `back` as it can.
local function basis(along: Vector3, back: Vector3): CFrame
	local up = along.Unit
	local side = up:Cross(back)
	if side.Magnitude < TINY then
		side = up:Cross(if math.abs(up.X) < 0.9 then Vector3.xAxis else Vector3.yAxis)
	end
	return CFrame.fromMatrix(Vector3.zero, side.Unit, up, side.Unit:Cross(up))
end

-- How much the elbow bends for the hand to be `far` studs from the shoulder: what does not turn with
-- it, along X, is left out of the triangle.
local function bendFor(upper: Vector3, lower: Vector3, far: number): number
	local across = upper.X + lower.X
	local a = math.sqrt(upper.Y ^ 2 + upper.Z ^ 2)
	local b = math.sqrt(lower.Y ^ 2 + lower.Z ^ 2)
	local flat = math.sqrt(math.max(far ^ 2 - across ^ 2, 0))
	flat = math.clamp(flat, math.abs(a - b) + SLACK, a + b - SLACK)
	return math.pi - math.acos(math.clamp((a ^ 2 + b ^ 2 - flat ^ 2) / (2 * a * b), -1, 1))
end

-- How the joints of `arm` turn for its hand to be at `target`, from its shoulder and along the axes of
-- the torso, or as near as it reaches. The inside of the elbow faces away from `back`.
function LimbRules.reach(arm: Arm, target: Vector3, back: Vector3): Reach
	local lower = arm.lower
	local far = target.Magnitude
	if far < TINY then
		return { shoulder = CFrame.identity, elbow = CFrame.identity }
	end
	local elbow = if lower
		then CFrame.Angles(bendFor(arm.upper, lower, far), 0, 0)
		else CFrame.identity
	local tip = if lower then arm.upper + elbow * lower else arm.upper
	return {
		shoulder = basis(target, back) * basis(tip, Vector3.zAxis):Inverse(),
		elbow = elbow,
	}
end

-- How deep the sole is under the hip of a leg turned `hip` from straight down, with its knee turned
-- `knee` from there.
function LimbRules.depth(legs: Pose.Legs, hip: number, knee: number): number
	return legs.thigh * math.cos(hip) + legs.shin * math.cos(hip + knee)
end

return LimbRules
