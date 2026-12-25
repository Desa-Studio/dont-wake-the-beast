--!strict
-- Companions: how the best beast of each pen follows its player around, small (spec 007, M1). Lengths are
-- studs, times are seconds and turns are degrees.

export type CompanionsConfig = {
	-- The attributes of the Player that tell every client which beast follows them (the key of
	-- Rules/CompanionRules), whether it is away or asleep, and how many deliveries it cheered.
	read Attributes: { read Key: string, read Mood: string, read Cheers: string },
	-- How many times its size a beast is drawn, and how tall it is at most and at least.
	read Share: number,
	read TallMost: number,
	read TallLeast: number,
	-- How far from its player it walks, and how far off the line right behind them: far enough that it does
	-- not stand between them and the camera, nor under the edge of a phone as they run.
	read FollowStuds: number,
	read SideDegrees: number,
	-- It sets off once its player is farther than StartStuds, or nearer than NearStuds, where it never
	-- lets them get; and it never trails by more than LeashStuds.
	read StartStuds: number,
	read NearStuds: number,
	read LeashStuds: number,
	-- A player who went farther than this in one frame was moved: it is beside them at once.
	read JumpStuds: number,
	-- How soon it closes the distance, gets round to its side, turns to where it goes and believes the
	-- speed of its player: shares per second. It goes round at OrbitMost degrees per second at most.
	read FollowRate: number,
	read OrbitRate: number,
	read OrbitMost: number,
	read TurnRate: number,
	read PaceRate: number,
	-- Slower than StillStuds per second somebody stands, and from RunStuds on it runs.
	read StillStuds: number,
	read RunStuds: number,
	-- How many times its own height the feet of a creature go in a second of its clips, and how much slower
	-- and faster than they were made those are played to keep up with the ground. What is left it covers
	-- in leaps, up to LeapMost times as long and as high as its bounce.
	read RunStride: number,
	read WalkStride: number,
	read PaceLeast: number,
	read PaceMost: number,
	read LeapMost: number,
	-- How long it stands before it sits down.
	read SitSeconds: number,
	-- Where it sleeps while its player trains: this far to the right of them, off the treadmill.
	read BedStuds: number,
	-- Each jump of joy.
	read JoySeconds: number,
	read JoyStuds: number,
	-- How many times it jumps for a delivery, and for a tap.
	read CheerJumps: number,
	read TapJumps: number,
	-- Farther than ReachStuds from the camera a companion is not drawn, and the own one goes while the
	-- camera is nearer than CloseStuds to its player, and is back CloseMargin further. What is drawn
	-- stays so ReachMargin further.
	read ReachStuds: number,
	-- The same, for the others, on a client that shows less.
	read LowReachStuds: number,
	read CloseStuds: number,
	read CloseMargin: number,
	read ReachMargin: number,
	-- From how far a tap reaches it.
	read TapStuds: number,
	-- As it goes, it bounces: this high, one with legs and one of blocks, once every StrideStuds.
	read BounceStuds: number,
	read BlockBounceStuds: number,
	read StrideStuds: number,
	-- How soon its bounce, its seat and its pace change: a share per second.
	read EaseRate: number,
	-- Sitting, its nose is this far up; it turns about its front legs, which are at FrontShare of what is
	-- ahead of its middle.
	read SitDegrees: number,
	read FrontShare: number,
	-- How long it takes to come, growing from PopFrom of its size.
	read PopSeconds: number,
	read PopFrom: number,
	-- The heart of a tap: how big, how long it lasts, how high it goes and its colors.
	read Heart: {
		read Studs: number,
		read Seconds: number,
		read RiseStuds: number,
		read Color: Color3,
		read Shine: Color3,
	},
}

local Companions: CompanionsConfig = table.freeze({
	Attributes = table.freeze({
		Key = "Companion",
		Mood = "CompanionMood",
		Cheers = "CompanionCheers",
	}),
	Share = 1 / 3,
	TallMost = 3,
	TallLeast = 1.3,
	FollowStuds = 4,
	SideDegrees = 60,
	StartStuds = 5,
	NearStuds = 2.2,
	LeashStuds = 9,
	JumpStuds = 25,
	FollowRate = 6,
	OrbitRate = 3.5,
	OrbitMost = 200,
	TurnRate = 10,
	PaceRate = 8,
	StillStuds = 0.5,
	RunStuds = 7,
	RunStride = 2.2,
	WalkStride = 0.75,
	PaceLeast = 0.8,
	PaceMost = 2.5,
	LeapMost = 2,
	SitSeconds = 1.5,
	BedStuds = 6.5,
	JoySeconds = 0.42,
	JoyStuds = 1.1,
	CheerJumps = 3,
	TapJumps = 1,
	ReachStuds = 80,
	LowReachStuds = 30,
	CloseStuds = 6,
	CloseMargin = 1.5,
	ReachMargin = 5,
	TapStuds = 40,
	BounceStuds = 0.22,
	BlockBounceStuds = 0.45,
	StrideStuds = 3.2,
	EaseRate = 9,
	SitDegrees = 24,
	FrontShare = 0.6,
	PopSeconds = 0.3,
	PopFrom = 0.2,
	Heart = table.freeze({
		Studs = 1,
		Seconds = 1,
		RiseStuds = 1.8,
		Color = Color3.fromRGB(255, 72, 120),
		Shine = Color3.fromRGB(255, 214, 226),
	}),
})

return Companions
