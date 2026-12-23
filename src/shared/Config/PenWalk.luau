--!strict
-- PenWalk: how the beasts of a pen stroll about it (decision D99). Lengths are studs.

export type PenWalkConfig = {
	-- How fast a beast walks, in studs per second.
	read WalkStuds: number,
	-- Every leg of a stroll lasts this long: the beast walks to its next spot and rests there until
	-- the leg is over.
	read LegSeconds: number,
	-- How long a beast takes to turn half round. It goes forward only as far as it already faces
	-- the way, so it never slides sideways.
	read TurnSeconds: number,
	-- How close to the fence of the pen a beast goes.
	read Margin: number,
	-- The spots where the beasts rest: a grid of Columns by Rows, always more of them than beasts
	-- (Config/Economy.PenMax), and how far off its spot along each axis a beast may stop, so that
	-- nobody sees the grid.
	read Columns: number,
	read Rows: number,
	read Jitter: number,
	-- How far the next spot of a beast is, whenever there is one left at that distance.
	read NextMin: number,
	read NextMax: number,
	-- Nearer than CloseStuds to the camera a pen moves every frame; up to NearStuds, at most once
	-- every NearSeconds, a little less than three frames; farther, a few times per second.
	read CloseStuds: number,
	read NearStuds: number,
	read NearSeconds: number,
	-- How many times as long as wide a beast is, for those that stand still to leave each other room.
	read LongTimes: number,
	-- A beast drawn with blocks has no legs to move: it goes in small hops, this high and this long.
	read HopStuds: number,
	read HopSeconds: number,
}

local PenWalk: PenWalkConfig = table.freeze({
	WalkStuds = 2.5,
	LegSeconds = 14,
	TurnSeconds = 1.2,
	Margin = 3,
	Columns = 7,
	Rows = 5,
	Jitter = 0.5,
	NextMin = 3.5,
	NextMax = 10,
	CloseStuds = 30,
	NearStuds = 60,
	NearSeconds = 1 / 22,
	LongTimes = 2,
	HopStuds = 0.2,
	HopSeconds = 0.45,
})

return PenWalk
