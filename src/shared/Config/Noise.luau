--!strict
-- Noise: how the noise a player makes is drawn on the ground (NoiseView): a wave from their feet to where a
-- sleeping beast hears them, which is Config/Trip.NoticeDistance. Only a drawing: who hears is the server's. Lengths
-- in studs, times in seconds.

-- How a wave looks: its color, how wide its line is, and the pieces it is made of, each `Share` of its part of
-- the circle: whole when nobody hears, broken when somebody does, for who does not tell the colors apart.
export type WaveLook = {
	read Color: Color3,
	-- How much it lets through, from 0 to 1.
	read Through: number,
	read Width: number,
	read Pieces: number,
	read Share: number,
}

export type NoiseConfig = {
	-- How many times as far as it is heard a sleeping beast may be for the noise to be worth showing.
	read NearFactor: number,
	-- How far from the camera, which is behind the player, the beasts around them are looked for.
	read SeenStuds: number,
	-- How often it looks at who hears.
	read CheckSeconds: number,
	-- A wave: how long it grows, from which share of its size, when it begins to fade and when it is gone;
	-- and how long after it began the next one goes, while the noise lasts.
	read GrowSeconds: number,
	read From: number,
	read FadeAt: number,
	read Seconds: number,
	read EverySeconds: number,
	-- How far over the ground it goes.
	read Lift: number,
	read Quiet: WaveLook,
	read Heard: WaveLook,
}

local Noise: NoiseConfig = table.freeze({
	NearFactor = 2,
	SeenStuds = 80,
	CheckSeconds = 0.1,
	GrowSeconds = 0.35,
	From = 0.15,
	FadeAt = 0.6,
	Seconds = 0.9,
	EverySeconds = 1.1,
	Lift = 0.25,
	Quiet = table.freeze({
		Color = Color3.fromRGB(255, 255, 255),
		Through = 0.3,
		Width = 0.35,
		Pieces = 1,
		Share = 1,
	}),
	Heard = table.freeze({
		Color = Color3.fromRGB(255, 105, 20),
		Through = 0.05,
		Width = 0.9,
		Pieces = 10,
		Share = 0.6,
	}),
})

return Noise
