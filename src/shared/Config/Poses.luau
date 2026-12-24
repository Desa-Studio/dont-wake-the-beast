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
	-- At rest: how far it leans, how much it breathes, how often, and how the head hangs.
	read RestLean: number,
	read Breath: number,
	read BreathsPerSecond: number,
	read RestHead: number,
	-- From this speed on it is walking.
	read MovingSpeed: number,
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
	-- How long the gait takes to change with the speed.
	read EaseSeconds: number,
	-- Farther than this from the camera a player keeps the animation of their avatar.
	read MaxDistance: number,
	-- How often the client looks again at which treadmills, carts and characters there are.
	read CheckSeconds: number,
	-- Rising or falling faster than this, the legs are in the air.
	read AirSpeed: number,
	read Run: RunLook,
	read Tired: TiredLook,
	read Pull: PullLook,
	read Blur: BlurLook,
}

local Poses: PosesConfig = table.freeze({
	BlendIn = 0.2,
	BlendOut = 0.18,
	EaseSeconds = 0.15,
	MaxDistance = 170,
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
		RestLean = 3,
		Breath = 4,
		BreathsPerSecond = 0.4,
		RestHead = 10,
		MovingSpeed = 1.5,
	}),
	Blur = table.freeze({ From = 0.6, Seconds = 0.13, Transparency = 0.25, Pale = 0.35 }),
})

return Poses
