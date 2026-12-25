--!strict
-- GuardLook: how each client shows the mother that runs after who took her beast (Config/Guards): how big
-- she is, how she gets up and runs, her shadow, her steps and the dark at the foot of the screen. Starting
-- values, seen by one person. Lengths in studs, times in seconds.

export type GuardLookConfig = {
	-- How many times a normal beast of her species she is drawn, but never taller, wider nor longer than these,
	-- so that she fits beside the player; and always at least LeastTimes, so that she is the big one of
	-- the two.
	read Times: number,
	read MostTall: number,
	read MostWide: number,
	read MostLong: number,
	read LeastTimes: number,
	-- How fast the drawing goes after the place the server gives, as a share per second, and how fast she
	-- turns.
	read Follow: number,
	read Turn: number,
	-- How long she takes to come out of the ground, and to sink in it at the end of LeaveSeconds.
	read PopSeconds: number,
	-- When, since she came out, she opens an eye and stands up.
	read Waking: { read PeekAt: number, read UpAt: number },
	-- The look back of the camera while she does: when it starts, how long it takes to turn, stays and
	-- comes back, all of it in less than Config/Guards.LeastRiseSeconds; and where it is seen from: so far
	-- from her head, and at least that share of her height, on the side of the player, and so low over the
	-- ground, at that share of her height.
	read Glance: {
		read From: number,
		read In: number,
		read Hold: number,
		read Out: number,
		read Room: number,
		read RoomByTall: number,
		read Up: number,
		read At: number,
	},
	-- As she gets near she runs beside them, to come out of the edge of the screen: how much room she leaves
	-- between the two, and from which gap she starts to go out and is all the way out, before her head passes
	-- the camera; how far ahead of her she looks for what is solid;
	-- and how much of that room, at least, lets her come level with them.
	read Aside: {
		read Room: number,
		read From: number,
		read Full: number,
		read Ahead: number,
		read Gap: number,
	},
	-- From this gap on she is shown nearer than she is, up to so much of the gap, with her head, at the end,
	-- as far from her middle as `Head` or more behind.
	read Near: { read From: number, read Share: number, read Head: number },
	-- How far apart her steps are and how high she bounces between two.
	read StepStuds: number,
	read BounceStuds: number,
	-- How much of her length her middle keeps from who she runs after, at least, plus a step: she never
	-- covers them.
	read ClearShare: number,
	-- As near as this share of her length to the line from the camera to them, she covers them.
	read CoverShare: number,
	-- How see-through she is while she stands between the camera and them and with the camera inside her,
	-- and how fast that comes and goes, as a share per second.
	read Between: number,
	read Inside: number,
	read Fade: number,
	-- From how far who she runs after feels her: 0 there and 1 when she catches them.
	read DreadStuds: number,
	-- The shake of the camera of one step when she is on their heels, in times a bump of the way.
	read StepShake: { read Seconds: number, read Studs: number },
	-- The puffs of a step and of her coming out of the ground.
	read StepDust: number,
	read RiseDust: number,
	-- What her steps throw up around the player once she is this close, from 0 to 1: dust and petals, or what
	-- there is on the ground of that biome.
	read Around: {
		read From: number,
		read Dust: number,
		read Petals: number,
		read Ahead: number,
		read Area: Vector3,
		read PetalSize: NumberSequence,
		read PetalLifetime: NumberRange,
		read PetalSpeed: NumberRange,
	},
	read Petals: { [string]: ColorSequence },
	-- Her shadow on the ground: how far ahead of her it goes, how wide it is as a share of her width, and
	-- how much of the ground shows through. From a gap of `From` studs it grows and, from `Full`, it goes
	-- `Past` the player: it catches them before she does.
	read Shadow: {
		read Ahead: number,
		read Wide: number,
		read Through: number,
		read Up: number,
		read From: number,
		read Full: number,
		read Past: number,
	},
	-- The dark that climbs from the foot of the screen: how much of it, at the most, and how dark.
	read Dark: { read Height: number, read Through: number, read Color: Color3 },
}

local function petals(from: Color3, to: Color3): ColorSequence
	return ColorSequence.new(from, to)
end

local PETALS: { [string]: ColorSequence } = {
	Meadow = petals(Color3.fromRGB(255, 122, 190), Color3.fromRGB(255, 214, 72)),
	Swamp = petals(Color3.fromRGB(126, 196, 88), Color3.fromRGB(70, 128, 74)),
	Canyon = petals(Color3.fromRGB(240, 170, 104), Color3.fromRGB(190, 104, 62)),
	Frost = petals(Color3.fromRGB(255, 255, 255), Color3.fromRGB(176, 224, 255)),
	Volcano = petals(Color3.fromRGB(255, 176, 62), Color3.fromRGB(232, 74, 32)),
}
table.freeze(PETALS)

local GuardLook: GuardLookConfig = table.freeze({
	Times = 1.7,
	MostTall = 15,
	MostWide = 9,
	MostLong = 16,
	LeastTimes = 1.15,
	Follow = 10,
	Turn = 8,
	PopSeconds = 0.15,
	Waking = table.freeze({ PeekAt = 0.2, UpAt = 0.42 }),
	Glance = table.freeze({
		From = 0.05,
		In = 0.18,
		Hold = 0.5,
		Out = 0.22,
		Room = 6,
		RoomByTall = 0.8,
		Up = 3.5,
		At = 0.5,
	}),
	Aside = table.freeze({ Room = 5, From = 34, Full = 20, Ahead = 9, Gap = 2 }),
	StepStuds = 7,
	BounceStuds = 0.9,
	ClearShare = 0.6,
	CoverShare = 0.25,
	Between = 0.65,
	Inside = 0.95,
	Fade = 8,
	DreadStuds = 40,
	StepShake = table.freeze({ Seconds = 0.7, Studs = 0.7 }),
	StepDust = 5,
	RiseDust = 24,
	Near = table.freeze({ From = 24, Share = 0.7, Head = 5.4 }),
	Around = table.freeze({
		From = 0.5,
		Dust = 6,
		Petals = 9,
		Ahead = 5,
		Area = Vector3.new(14, 0.2, 10),
		PetalSize = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.7, 0.45),
			NumberSequenceKeypoint.new(1, 0),
		}),
		PetalLifetime = NumberRange.new(0.6, 1),
		PetalSpeed = NumberRange.new(14, 24),
	}),
	Petals = PETALS,
	Shadow = table.freeze({
		Ahead = 9,
		Wide = 1.3,
		Through = 0.5,
		Up = 0.12,
		From = 34,
		Full = 20,
		Past = 5,
	}),
	Dark = table.freeze({ Height = 0.34, Through = 0.2, Color = Color3.fromRGB(18, 8, 26) }),
})

return GuardLook
