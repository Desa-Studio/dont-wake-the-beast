--!strict
-- Poses: how the body of a player moves while they train, pull their cart or carry a beast (spec 005,
-- decision D10). Only a drawing: nothing here changes a speed, a time or a rule. Angles in degrees,
-- lengths in studs, times in seconds.

-- One gait: the numbers of a slow one and of a fast one, or of a light load and of a heavy one.
export type Range = { read [number]: number }

export type RunLook = {
	-- Steps of both legs per second, and how far a leg swings each way.
	read Cadence: Range,
	read Swing: Range,
	-- How much the knee folds while its leg comes forward, and how high the body hops.
	read Flex: Range,
	read Hop: Range,
	read Lean: Range,
	-- The arms: how far they pump, and how bent the elbows are.
	read ArmSwing: Range,
	read Elbow: number,
	read ArmOut: number,
	-- How far the shoulders turn with the arms.
	read Twist: number,
}

export type TiredLook = {
	-- When a runner starts to tire and when they are as tired as they get.
	read From: number,
	read Full: number,
	-- Then, every so often, they get their breath back for a moment.
	read WindEvery: number,
	read WindSeconds: number,
	-- What it takes from the cadence and from the pump of the arms, as a share.
	read CadenceLoss: number,
	read ArmLoss: number,
	-- How far the back hunches, the head hangs, the elbows open and the body sways.
	read Hunch: number,
	read Head: number,
	read ElbowDrop: number,
	read Sway: number,
}

export type PullLook = {
	-- Where the handle ends on each side of the HumanoidRootPart (decision D11).
	read Handle: Vector3,
	-- The first number of each is an empty cart; the second, the heaviest load.
	read Lean: Range,
	read Swing: Range,
	-- How far a whole step of both legs goes at walking speed, and how much further it does for each
	-- stud per second.
	read Stride: Range,
	read StridePerSpeed: number,
	read MaxCadence: number,
	read Flex: number,
	-- How bent the legs are all the time, which lowers the body to pull.
	read Crouch: Range,
	-- How far the body rocks to the leg that pushes.
	read Rock: Range,
	-- How far it rocks to each side to calm what is in the cart.
	read CalmRock: number,
	-- At rest: how far it leans, how much it breathes, how often, and how the head hangs.
	read RestLean: number,
	read Breath: number,
	read BreathsPerSecond: number,
	read RestHead: number,
	-- From this speed on it is walking.
	read MovingSpeed: number,
}

-- A beast in the arms. The first number of a range is that of a light one; the second, the heaviest.
export type CarryLook = {
	-- Where the hands are, from the root, for somebody who rocks what another player carries.
	read EmptyHands: { read left: Vector3, read right: Vector3 },
	-- Under this load the carrier walks as their avatar does; from the second one on, as told here.
	read Heavy: Range,
	-- How far the back arches, how bent the legs are and how far apart.
	read Arch: Range,
	read Bend: Range,
	read Apart: Range,
	read Swing: Range,
	read Flex: number,
	read Stride: Range,
	read StridePerSpeed: number,
	-- How far the body waddles to each side with a step.
	read Waddle: Range,
	-- How much lower a heavy beast is held, and how much nearer the body the hands under it are.
	read Sink: number,
	read Near: number,
	-- Standing, every so often they hitch a heavy beast up: how high and how often.
	read Hitch: number,
	read HitchEvery: number,
	-- How long it takes to lift one off the ground, and how deep they go down for it.
	read LiftSeconds: number,
	read LiftBend: number,
	read LiftLean: number,
	read LiftDrop: number,
	-- To calm it: how far they rock it, how far to a side, how often, and how far the head bows to it.
	read RockTurn: number,
	read RockStuds: number,
	read RocksPerSecond: number,
	read RockHead: number,
	-- How long rocking takes to come and go.
	read RockEase: number,
}

-- What takes a moment: crouching over a beast to catch it, putting one down and the fright when one
-- wakes up.
export type MomentsLook = {
	-- Where the hands go to catch it, how much they pat it and how often, and how the body bends.
	read CatchHands: Vector3,
	read CatchPat: number,
	read CatchPatsPerSecond: number,
	read CatchBend: number,
	read CatchLean: number,
	read DropSeconds: number,
	read DropBend: number,
	read DropLean: number,
	read DropHands: Vector3,
	read DropStuds: number,
	read FrightSeconds: number,
	read FrightArch: number,
	read FrightArms: number,
	read FrightShake: number,
	read FrightHop: number,
}

-- Going on tiptoe by a sleeping beast, and asking for silence (spec 007, A1).
export type SneakLook = {
	-- How near a sleeping beast has to be, from how far they walk again as always, and how far from the
	-- camera a beast still has the players around it tiptoe.
	read NearStuds: number,
	read LeaveStuds: number,
	read SeenStuds: number,
	-- Who goes this many times as fast as they walk is running.
	read RunShare: number,
	-- How long they stand before they ask for silence, for how long, and how often.
	read StillSeconds: number,
	read HushSeconds: number,
	read HushEvery: number,
	-- The steps: how long one of both legs is, how much longer for each stud per second, and how many
	-- there are at most per second.
	read Stride: number,
	read StridePerSpeed: number,
	read MaxCadence: number,
	read Swing: number,
	read Flex: number,
	-- How bent the legs are standing and walking, how far the back leans, how high the heels are and
	-- how much the body rises for it and with each step.
	read Bend: Range,
	read Lean: number,
	read Heel: number,
	read Rise: number,
	read Hop: number,
	-- The arms, up before the chest with the hands hanging, and how far they go with a step.
	read Arm: number,
	read ArmOut: number,
	read ArmSwing: number,
	read Elbow: number,
	read Wrist: number,
	-- How far the head looks to each side while they stand, and how often.
	read Look: number,
	read LooksPerSecond: number,
	-- Asking for silence: how bent the legs are, how far they lean, and the other arm.
	read HushBend: number,
	read HushLean: number,
	read HushArm: number,
	-- The finger at the lips, and how far under the middle of the head it starts, as a share of it.
	read FingerSize: Vector3,
	read FingerBase: number,
	-- How much of all this who asked Roblox for less motion sees.
	read LessMotion: number,
}

export type BlurLook = {
	-- How much of the top effort it takes to start, and how the legs smear from there on.
	read From: number,
	read Seconds: number,
	read Transparency: number,
	-- How much paler than the leg the smear is, from 0 to 1: a dark one would not show.
	read Pale: number,
}

export type PosesConfig = {
	-- How long a pose takes to come and to go.
	read BlendIn: number,
	read BlendOut: number,
	-- How long the body takes from one pose to another.
	read TurnSeconds: number,
	-- How long the gait takes to change with the speed.
	read EaseSeconds: number,
	-- Farther than this from the camera a player keeps the animation of their avatar.
	read MaxDistance: number,
	-- Farther than this its pose is made again only once in so many seconds.
	read FarDistance: number,
	read FarSeconds: number,
	-- How often the client looks again at which treadmills, carts and characters there are.
	read CheckSeconds: number,
	-- Rising or falling faster than this, the legs are in the air.
	read AirSpeed: number,
	read Run: RunLook,
	read Tired: TiredLook,
	read Pull: PullLook,
	read Carry: CarryLook,
	read Moments: MomentsLook,
	read Sneak: SneakLook,
	read Blur: BlurLook,
}

local Poses: PosesConfig = table.freeze({
	BlendIn = 0.2,
	BlendOut = 0.18,
	TurnSeconds = 0.16,
	EaseSeconds = 0.15,
	MaxDistance = 170,
	FarDistance = 70,
	FarSeconds = 1 / 32,
	CheckSeconds = 0.25,
	AirSpeed = 8,
	Run = table.freeze({
		Cadence = table.freeze({ 1.5, 4.6 }),
		Swing = table.freeze({ 34, 62 }),
		Flex = table.freeze({ 70, 105 }),
		Hop = table.freeze({ 0.18, 0.3 }),
		Lean = table.freeze({ 7, 34 }),
		ArmSwing = table.freeze({ 38, 72 }),
		Elbow = 92,
		ArmOut = 9,
		Twist = 10,
	}),
	Tired = table.freeze({
		From = 15,
		Full = 40,
		WindEvery = 18,
		WindSeconds = 4,
		CadenceLoss = 0.18,
		ArmLoss = 0.5,
		Hunch = 16,
		Head = 30,
		ElbowDrop = 50,
		Sway = 9,
	}),
	Pull = table.freeze({
		Handle = Vector3.new(1.25, -0.4, 0.6),
		Lean = table.freeze({ 14, 32 }),
		Swing = table.freeze({ 34, 40 }),
		Stride = table.freeze({ 6.5, 4.5 }),
		StridePerSpeed = 0.1,
		MaxCadence = 4,
		Flex = 55,
		Crouch = table.freeze({ 3, 16 }),
		Rock = table.freeze({ 3, 8 }),
		CalmRock = 7,
		RestLean = 3,
		Breath = 4,
		BreathsPerSecond = 0.4,
		RestHead = 10,
		MovingSpeed = 1.5,
	}),
	Carry = table.freeze({
		EmptyHands = table.freeze({
			left = Vector3.new(-0.9, -0.2, -1.2),
			right = Vector3.new(0.9, -0.2, -1.2),
		}),
		Heavy = table.freeze({ 0.28, 0.4 }),
		Arch = table.freeze({ 4, 19 }),
		Bend = table.freeze({ 6, 20 }),
		Apart = table.freeze({ 2, 10 }),
		Swing = table.freeze({ 28, 22 }),
		Flex = 45,
		Stride = table.freeze({ 6, 3.6 }),
		StridePerSpeed = 0.08,
		Waddle = table.freeze({ 3, 8 }),
		Sink = 0.35,
		Near = 0.55,
		Hitch = 0.3,
		HitchEvery = 3.5,
		LiftSeconds = 0.4,
		LiftBend = 42,
		LiftLean = 38,
		LiftDrop = 1.2,
		RockTurn = 18,
		RockStuds = 0.32,
		RocksPerSecond = 0.9,
		RockHead = 18,
		RockEase = 0.3,
	}),
	Moments = table.freeze({
		CatchHands = Vector3.new(0.55, -1.35, -1.65),
		CatchPat = 0.22,
		CatchPatsPerSecond = 2.2,
		CatchBend = 48,
		CatchLean = 44,
		DropSeconds = 0.5,
		DropBend = 40,
		DropLean = 42,
		DropHands = Vector3.new(0.8, -1.5, -1.4),
		DropStuds = 1.6,
		FrightSeconds = 0.75,
		FrightArch = 20,
		FrightArms = 165,
		FrightShake = 16,
		FrightHop = 0.7,
	}),
	Sneak = table.freeze({
		NearStuds = 25,
		LeaveStuds = 28,
		SeenStuds = 100,
		RunShare = 1.2,
		StillSeconds = 2,
		HushSeconds = 2.5,
		HushEvery = 9,
		Stride = 4.2,
		StridePerSpeed = 0.08,
		MaxCadence = 3.4,
		Swing = 26,
		Flex = 78,
		Bend = table.freeze({ 16, 24 }),
		Lean = 24,
		Heel = 34,
		Rise = 0.18,
		Hop = 0.14,
		Arm = 50,
		ArmOut = 12,
		ArmSwing = 16,
		Elbow = 84,
		Wrist = 62,
		Look = 26,
		LooksPerSecond = 0.35,
		HushBend = 18,
		HushLean = 14,
		HushArm = 30,
		FingerSize = Vector3.new(0.24, 0.62, 0.24),
		FingerBase = 0.62,
		LessMotion = 0.5,
	}),
	Blur = table.freeze({ From = 0.6, Seconds = 0.13, Transparency = 0.25, Pale = 0.35 }),
})

return Poses
