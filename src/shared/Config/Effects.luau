--!strict
-- Effects: when `Beast effects` in Auto drops to Low (decision D98) and which marks of Speed are
-- celebrated. Starting values, not measured on a phone yet.

export type EffectsConfig = {
	-- A device whose saved quality level is from 1 to this one starts in Low.
	read LowQualityMax: number,
	-- A phone starts in Low, whatever Roblox picks for it, and goes up once if its average frame is under
	-- `FastFrameSeconds` for `FastSeconds` in a row.
	read FastFrameSeconds: number,
	read FastSeconds: number,
	-- Nothing is measured while the game loads.
	read WarmupSeconds: number,
	-- An average frame longer than this is slow.
	read SlowFrameSeconds: number,
	-- How many slow seconds in a row drop it to Low.
	read SlowSeconds: number,
	-- The window of the exponential mean of the frames. Long frames weigh more in it: a game that goes in
	-- fits and starts is slow before its frames per second say so.
	read AverageSeconds: number,
	-- A frame longer than this does not count: a hitch, or the first one of a phone that comes back from
	-- another app.
	read HitchSeconds: number,
	-- A window without the focus may run slower on purpose, in frames shorter than a hitch: nothing is
	-- measured then, nor for this long once the focus is back.
	read RefocusSeconds: number,
	-- The marks of Speed celebrated when they are passed, from the lowest to the highest.
	read SpeedMarks: { number },
	-- How many studs past the edge of their own plate a player still collects in person: they run on
	-- while the news of the coins comes from the server.
	read PlateStuds: number,
}

local Effects: EffectsConfig = table.freeze({
	LowQualityMax = 3,
	FastFrameSeconds = 1 / 50,
	FastSeconds = 5,
	WarmupSeconds = 15,
	SlowFrameSeconds = 1 / 28,
	SlowSeconds = 5,
	AverageSeconds = 1,
	HitchSeconds = 0.5,
	RefocusSeconds = 1,
	SpeedMarks = table.freeze({ 150, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000 }),
	PlateStuds = 12,
})

return Effects
