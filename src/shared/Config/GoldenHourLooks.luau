--!strict
-- GoldenHourLooks: what the Golden Hour looks like (spec 012, AS): the light of a late afternoon over all the map and
-- the paper lanterns that float round each player. Controllers/NightView/Hour draws it.
local Ambience = require(script.Parent.Ambience)

export type GoldenHourLooksConfig = {
	-- Its light, laid over that of each biome, and how much of it.
	read Light: Ambience.Ambience,
	read Share: number,
	-- How long all of it takes to come and to go.
	read FadeSeconds: number,
	-- How many times as large as the sign of a stand its own is: it is read from the plots.
	read SignScale: number,
	read Lanterns: {
		read Count: number,
		-- They fill a square this wide with the player in the middle, between these two heights over the ground.
		read Span: number,
		read Low: number,
		read High: number,
		read Body: Vector3,
		read Cap: Vector3,
		-- One of these each, in turns; and the dark one of what holds the paper, which tells them on a bright sky.
		read Papers: { Color3 },
		read Frame: Color3,
		-- How far they go up and down and in how long, how fast the air takes them, in studs per second, and how
		-- much they turn meanwhile, in degrees.
		read Bob: number,
		read BobSeconds: number,
		read Drift: number,
		read Sway: number,
		-- How far under their place they come from, and over it they go.
		read Rise: number,
		-- They fade over this many studs before the edge of the square, where they jump to the other side.
		read Edge: number,
	},
}

local C, RGB = Color3.new, Color3.fromRGB

local GoldenHourLooks: GoldenHourLooksConfig = table.freeze({
	-- Under the sky of Volcano, from peach to violet: a golden haze over the blue one of the day looks dirty. It is the
	-- hour of Meadow, or every shadow of the map would swing. Both jump at night, when nobody sees it.
	Light = table.freeze({
		ClockTime = Ambience.Stages.Meadow.ClockTime,
		Brightness = 3.1,
		Ambient = C(0.5, 0.36, 0.42),
		OutdoorAmbient = C(0.62, 0.44, 0.46),
		Shift = C(0.42, 0.17, 0),
		Density = 0.3,
		Haze = 1.4,
		Air = RGB(255, 176, 112),
		Decay = RGB(255, 136, 90),
		Tint = RGB(255, 244, 224),
		Saturation = 0.12,
		Sky = Ambience.Stages.Volcano.Sky,
	}) :: Ambience.Ambience,
	Share = 0.8,
	FadeSeconds = 6,
	SignScale = 2.4,
	Lanterns = table.freeze({
		Count = 16,
		Span = 340,
		Low = 28,
		High = 66,
		Body = Vector3.new(4, 5, 4),
		Cap = Vector3.new(4.6, 0.8, 4.6),
		-- Neon shines twice as bright as its colour: dark ones, or they burn out to white.
		Papers = table.freeze({ RGB(214, 112, 20), RGB(206, 78, 44), RGB(200, 138, 30) }),
		Frame = RGB(96, 52, 34),
		Bob = 2.5,
		BobSeconds = 9,
		Drift = 1.2,
		Sway = 5,
		Rise = 30,
		Edge = 40,
	}),
})

return GoldenHourLooks
