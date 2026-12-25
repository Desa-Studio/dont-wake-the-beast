--!strict
-- PenWalk: how the beasts of a pen take their places in it and stroll (decision D99, spec 005). Lengths
-- are studs.

export type PenWalkConfig = {
	-- How fast a beast strolls, in studs per second, but for what each one does more or less.
	read WalkStuds: number,
	-- Those on the ring stroll together for StrollSeconds and then rest for RestSeconds, over and over.
	read StrollSeconds: number,
	read RestSeconds: number,
	-- How much farther than another one a beast may go in a turn, where there is room.
	read PaceStuds: number,
	-- Those in the rows are awake for AwakeShare of every WakeSeconds, each at its own time.
	read WakeSeconds: number,
	read AwakeShare: number,
	-- What is left between two beasts, and the round of the inner side of the ring at its corners.
	read Gap: number,
	read Corner: number,
	-- How far out of the pen a long beast may swing as it turns a corner.
	read Over: number,
	-- The share of the beasts that are on the ring at least.
	read Strollers: number,
	-- The most room a beast takes in a pen: a giant is drawn there smaller, or it would shrink them all.
	read MostWide: number,
	read MostLong: number,
	-- How fast a beast goes to its new place when another one comes, in studs per second, how long it
	-- takes at least, and how far that has to be for it to turn to where it goes.
	read SeatStuds: number,
	read SeatSeconds: number,
	read TurnStuds: number,
	-- Nearer than CloseStuds to the camera a pen moves every frame; up to NearStuds, at most once
	-- every NearSeconds, a little less than three frames; farther, a few times per second.
	read CloseStuds: number,
	read NearStuds: number,
	read NearSeconds: number,
	-- A beast drawn with blocks has no legs to move: it goes in small hops, this high and this long.
	read HopStuds: number,
	read HopSeconds: number,
	-- How many drawings no pen shows are kept of each kind of beast, for the next one like it.
	read SparesPerKind: number,
}

local PenWalk: PenWalkConfig = table.freeze({
	WalkStuds = 2.5,
	StrollSeconds = 9,
	RestSeconds = 9,
	PaceStuds = 6,
	WakeSeconds = 30,
	AwakeShare = 0.6,
	Gap = 0.25,
	Corner = 2,
	Over = 0.4,
	Strollers = 0.25,
	MostWide = 6,
	MostLong = 10,
	SeatStuds = 5,
	SeatSeconds = 0.6,
	TurnStuds = 1.5,
	CloseStuds = 30,
	NearStuds = 60,
	NearSeconds = 1 / 22,
	HopStuds = 0.2,
	HopSeconds = 0.45,
	SparesPerKind = 12,
})

return PenWalk
