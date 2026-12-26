--!strict
-- Haptics: how each vibration feels and when it may come again (spec 013). Many phones can only turn their
-- motor on and off: what tells one from another is its shape in time, not its strength. Starting values,
-- which nobody has felt on a real phone yet.
local Haptic = require(script.Parent.Parent.Types.Haptic)

-- A point of a vibration: its milliseconds from the start and how strong it is there, from 0 to 1. Between
-- two points it goes straight from one to the other. Under 0.1 some devices do nothing.
export type Point = { read Ms: number, read Strength: number }

export type Vibration = {
	-- Of two at once the player feels the one with the higher rank.
	read Rank: number,
	-- The least seconds between two of them.
	read GapSeconds: number,
	-- In order, the last one at 0.
	read Points: { Point },
}

export type HapticsConfig = {
	-- The heart beats each BeatSeconds of the last HeartSeconds before a beast wakes up.
	read HeartSeconds: number,
	read BeatSeconds: number,
	read Vibrations: { [Haptic.Name]: Vibration },
}

-- Reads pairs of milliseconds and strength.
local function points(pairsOf: { { number } }): { Point }
	local list: { Point } = {}
	for _, pair in pairsOf do
		table.insert(list, table.freeze({ Ms = pair[1], Strength = pair[2] }))
	end
	return table.freeze(list)
end

local VIBRATIONS: { [Haptic.Name]: Vibration } = {
	-- One dry tap.
	Stumble = table.freeze({
		Rank = 2,
		GapSeconds = 1,
		Points = points({ { 0, 0.6 }, { 80, 0.6 }, { 90, 0 } }),
	}),
	-- A long blow that dies away.
	Ram = table.freeze({
		Rank = 4,
		GapSeconds = 1,
		Points = points({ { 0, 1 }, { 180, 1 }, { 420, 0 } }),
	}),
	-- Two soft beats, the second one longer.
	Heartbeat = table.freeze({
		Rank = 1,
		GapSeconds = 0.6,
		Points = points({
			{ 0, 0.4 },
			{ 60, 0.4 },
			{ 70, 0 },
			{ 160, 0 },
			{ 170, 0.5 },
			{ 250, 0.5 },
			{ 260, 0 },
		}),
	}),
	-- Three hard blows in a row. Of two beasts, each one is felt unless they wake up together.
	Awake = table.freeze({
		Rank = 5,
		GapSeconds = 0.7,
		Points = points({
			{ 0, 1 },
			{ 140, 1 },
			{ 150, 0 },
			{ 210, 0 },
			{ 220, 1 },
			{ 360, 1 },
			{ 370, 0 },
			{ 430, 0 },
			{ 440, 1 },
			{ 660, 1 },
			{ 680, 0 },
		}),
	}),
	-- A wave that rises and stops short.
	Prize = table.freeze({
		Rank = 3,
		GapSeconds = 1,
		Points = points({ { 0, 0.15 }, { 380, 0.8 }, { 400, 0 } }),
	}),
}
table.freeze(VIBRATIONS)

local Haptics: HapticsConfig = table.freeze({
	HeartSeconds = 4,
	BeatSeconds = 1,
	Vibrations = VIBRATIONS,
})

return Haptics
