--!strict
-- TripEnd: what the game says and gives when a trip ends badly or by a hair (spec 007, J2): why a beast
-- woke up, the Speed that comforts whoever loses one, and the coins of arriving just in time.

export type TripEndConfig = {
	-- What the hazards of a trip take from a bar, all together, before one of them is to blame for the
	-- escape and not the Speed of the player: a ram, or three potholes.
	read BlameFrom: number,
	-- A beast lost this many studs closer to home than where it was taken comforts its player with what
	-- their treadmill gives in ComfortSeconds, without what they bought in the shop, and not again until
	-- ComfortAgainSeconds later.
	read ComfortStuds: number,
	read ComfortSeconds: number,
	read ComfortAgainSeconds: number,
	-- A beast that would have woken up within CloseSeconds arrives just in time, and pays what it makes in
	-- CloseCoinSeconds. A Calm that late saves it, and pays nothing.
	read CloseSeconds: number,
	read CloseCoinSeconds: number,
}

local TripEnd: TripEndConfig = table.freeze({
	BlameFrom = 20,
	ComfortStuds = 40,
	ComfortSeconds = 10,
	ComfortAgainSeconds = 60,
	CloseSeconds = 6,
	CloseCoinSeconds = 30,
})

return TripEnd
