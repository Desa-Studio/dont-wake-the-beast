--!strict
-- GuardLook: how each client shows the mother that runs after who took her beast (Config/Guards): how big
-- she is, how she gets up and runs, her shadow, her steps and the dark at the foot of the screen. Starting
-- values, seen by one person. Lengths in studs, times in seconds.

export type GuardLookConfig = {
	-- How many times a normal beast of her species she is drawn, but never taller than MostTall, and
	-- always at least LeastTimes, so that she is the big one of the two.
	read Times: number,
	read MostTall: number,
	read LeastTimes: number,
	-- How fast the drawing goes after the place the server gives, as a share per second, and how fast she
	-- turns.
	read Follow: number,
	read Turn: number,
	-- How long she takes to come out of the ground, and to sink in it at the end of LeaveSeconds.
	read PopSeconds: number,
	-- How far apart her steps are and how high she bounces between two.
	read StepStuds: number,
	read BounceStuds: number,
	-- How much of her length her middle keeps from who she runs after, at least, plus a step: she never
	-- covers them.
	read ClearShare: number,
	-- How see-through she is while she stands between the camera and them, and how fast that comes and
	-- goes, as a share per second.
	read Between: number,
	read Fade: number,
	-- From how far who she runs after feels her: 0 there and 1 when she catches them.
	read DreadStuds: number,
	-- The shake of the camera of one step when she is on their heels, in times a bump of the way.
	read StepShake: { read Seconds: number, read Studs: number },
	-- The puffs of a step and of her coming out of the ground.
	read StepDust: number,
	read RiseDust: number,
	-- Her shadow on the ground: how far ahead of her it goes, how wide it is as a share of her length, and
	-- how much of the ground shows through.
	read Shadow: { read Ahead: number, read Wide: number, read Through: number, read Up: number },
	-- The dark that climbs from the foot of the screen: how much of it, at the most, and how dark.
	read Dark: { read Height: number, read Through: number, read Color: Color3 },
}

local GuardLook: GuardLookConfig = table.freeze({
	Times = 1.7,
	MostTall = 15,
	LeastTimes = 1.15,
	Follow = 10,
	Turn = 8,
	PopSeconds = 0.4,
	StepStuds = 7,
	BounceStuds = 0.9,
	ClearShare = 0.6,
	Between = 0.65,
	Fade = 8,
	DreadStuds = 40,
	StepShake = table.freeze({ Seconds = 0.7, Studs = 0.7 }),
	StepDust = 5,
	RiseDust = 24,
	Shadow = table.freeze({ Ahead = 9, Wide = 0.9, Through = 0.55, Up = 0.12 }),
	Dark = table.freeze({ Height = 0.34, Through = 0.2, Color = Color3.fromRGB(18, 8, 26) }),
})

return GuardLook
