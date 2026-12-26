--!strict
-- Pose: how a character's body is held by Controllers/Poses, joint by joint. Every turn is measured
-- from the avatar standing straight with its arms down, along the axes of the part the joint hangs
-- from, so the same pose fits an R15 and an R6 avatar: a positive turn about X brings a limb forward
-- and leans the body back.

-- What moves: the names of an R15 avatar. An R6 one has neither elbows, knees, wrists nor ankles.
export type JointName =
	"Root"
	| "Waist"
	| "Neck"
	| "LeftShoulder"
	| "LeftElbow"
	| "LeftWrist"
	| "RightShoulder"
	| "RightElbow"
	| "RightWrist"
	| "LeftHip"
	| "LeftKnee"
	| "LeftAnkle"
	| "RightHip"
	| "RightKnee"
	| "RightAnkle"

-- Where the hands go, from the HumanoidRootPart.
export type Hands = { read left: Vector3, read right: Vector3 }

export type Pose = {
	-- Every joint has one: PoseRules.straight makes them all. `Root` also moves the body, in studs from the
	-- HumanoidRootPart.
	read turns: { [JointName]: CFrame },
	-- With it, the arms reach for these places and the turns of shoulders and elbows do not count.
	hands: Hands?,
	-- With it, the right hand is under the chin, wherever the head of this avatar is, for a finger at the lips.
	lips: boolean,
	-- How much of the hips, the back and the head is the pose's, from 0, those of the animation, to 1,
	-- and how much of the legs.
	body: number,
	legs: number,
	-- Another one each time the pose is made again.
	serial: number,
}

-- How long the legs of an avatar are, in studs: from the hip to the knee and from there to the sole.
-- A leg of one piece is all thigh.
export type Legs = { read thigh: number, read shin: number }

return {}
