--!strict
-- Ambience: the light of each stage of the map (decision D13 of spec 003), which changes only for the
-- player who walks into it (Controllers/AmbienceView). The base has no row: its light is the one of the
-- place (default.project.json, decision D115 of spec 001), under the sky of Meadow.

-- The pictures of a sky: the one of its four sides, the one above and the one below (mapgen/skies.py).
export type Skybox = { read Side: string, read Up: string, read Down: string }

export type Ambience = {
	-- Where the sun is, in hours, and how strong. It is morning all over the map: from the east it lights
	-- the face of the giants of the west, which lie looking at the way.
	read ClockTime: number,
	read Brightness: number,
	-- What lights the shade, indoors and out, and what the sun adds to what it hits. By day the shade is
	-- as blue as the sun is warm: the beasts have no texture, and only that tells their faces apart
	-- (spec 008, T8). A white block shows 1.5 to 1.7 times as bright on its side in the sun.
	read Ambient: Color3,
	read OutdoorAmbient: Color3,
	read Shift: Color3,
	-- The air: how much of it, how much it hides, and its colour by the sun and away from it,
	-- which is also what shows under the horizon: the one of the foot of the sky.
	read Density: number,
	read Haze: number,
	read Air: Color3,
	read Decay: Color3,
	-- The colour of the whole picture and how vivid it is.
	read Tint: Color3,
	read Saturation: number,
	read Sky: Skybox,
	-- How many stars it has: none when absent.
	read Stars: number?,
	-- Whether it leaves the hour, the sky and the stars of the light it is laid over: they jump halfway, and
	-- at a gate the light under it is already another.
	read KeepsSky: boolean?,
}

export type AmbienceConfig = {
	-- Seconds a change takes.
	read Seconds: number,
	read Stages: { [string]: Ambience },
	-- The sky of the base.
	read HomeSky: Skybox,
	-- The light of the night all over the map (spec 007, J1), of a normal one and of a Golden Moon.
	-- That of the warning, before it falls.
	read Dusk: Ambience,
	read Night: Ambience,
	read GoldenNight: Ambience,
}

local RGB, C = Color3.fromRGB, Color3.new

local function sky(side: string, up: string, down: string): Skybox
	local prefix = "rbxassetid://"
	return table.freeze({ Side = prefix .. side, Up = prefix .. up, Down = prefix .. down })
end

local DAY = sky("98216980610681", "76677409286487", "95273023964598")

-- Spring noon.
local MEADOW: Ambience = table.freeze({
	ClockTime = 9.4,
	Brightness = 3.2,
	Ambient = C(0.34, 0.38, 0.52),
	OutdoorAmbient = C(0.4, 0.45, 0.6),
	Shift = C(0.34, 0.18, 0),
	Density = 0.24,
	Haze = 1.3,
	Air = RGB(206, 226, 244),
	Decay = RGB(190, 216, 240),
	Tint = RGB(255, 253, 246),
	Saturation = 0.06,
	Sky = DAY,
})

-- Green light under the trees.
local SWAMP: Ambience = table.freeze({
	ClockTime = 9,
	Brightness = 3,
	Ambient = C(0.33, 0.43, 0.48),
	OutdoorAmbient = C(0.39, 0.49, 0.55),
	Shift = C(0.2, 0.14, 0),
	Density = 0.36,
	Haze = 2,
	Air = RGB(150, 196, 176),
	Decay = RGB(132, 182, 156),
	Tint = RGB(244, 255, 248),
	Saturation = 0.05,
	Sky = sky("138876118387906", "88603492020753", "110380002485357"),
})

-- A golden morning.
local CANYON: Ambience = table.freeze({
	ClockTime = 8.6,
	Brightness = 3.1,
	Ambient = C(0.42, 0.38, 0.55),
	OutdoorAmbient = C(0.5, 0.45, 0.66),
	Shift = C(0.32, 0.13, 0),
	Density = 0.24,
	Haze = 1,
	Air = RGB(226, 206, 206),
	Decay = RGB(214, 176, 160),
	Tint = RGB(255, 249, 240),
	Saturation = 0.05,
	Sky = sky("81987360595087", "75409242864157", "95688230805257"),
})

-- A cold blue morning.
local FROST: Ambience = table.freeze({
	ClockTime = 8.6,
	Brightness = 2.7,
	Ambient = C(0.33, 0.38, 0.55),
	OutdoorAmbient = C(0.37, 0.43, 0.62),
	Shift = C(0.3, 0.16, 0),
	Density = 0.3,
	Haze = 1.4,
	Air = RGB(186, 196, 236),
	Decay = RGB(150, 160, 214),
	Tint = RGB(246, 249, 255),
	Saturation = 0.04,
	Sky = sky("101973420454642", "130065241099764", "119544125001172"),
})

-- Red ash and embers.
local VOLCANO: Ambience = table.freeze({
	ClockTime = 10.6,
	Brightness = 2.9,
	Ambient = C(0.5, 0.37, 0.5),
	OutdoorAmbient = C(0.58, 0.42, 0.57),
	Shift = C(0.32, 0.13, 0),
	Density = 0.3,
	Haze = 1.4,
	Air = RGB(200, 150, 150),
	Decay = RGB(206, 140, 116),
	Tint = RGB(255, 244, 236),
	Saturation = 0.05,
	Sky = sky("105536653390827", "71595590102849", "71260441563893"),
})

local STAGES: { [string]: Ambience } = {
	Meadow = MEADOW,
	Swamp = SWAMP,
	Canyon = CANYON,
	Frost = FROST,
	Volcano = VOLCANO,
}
table.freeze(STAGES)

-- The violet that says the night comes. It keeps the sun of each place: one that moved would swing every
-- shadow.
local DUSK: Ambience = table.freeze({
	ClockTime = 9,
	Brightness = 2,
	Ambient = C(0.46, 0.4, 0.62),
	OutdoorAmbient = C(0.5, 0.42, 0.7),
	Shift = C(0.06, 0, 0.06),
	Density = 0.34,
	Haze = 2,
	Air = RGB(188, 128, 232),
	Decay = RGB(150, 96, 210),
	Tint = RGB(206, 178, 250),
	Saturation = 0.1,
	Sky = DAY,
	KeepsSky = true,
})

-- Blue shade, never black: the way, the rocks and the beasts are made out by it. The sky with the darkest
-- top is that of Frost.
local NIGHT: Ambience = table.freeze({
	ClockTime = 0,
	Brightness = 2.6,
	Ambient = C(0.52, 0.52, 0.78),
	OutdoorAmbient = C(0.58, 0.6, 0.92),
	Shift = C(0, 0, 0.04),
	Density = 0.3,
	Haze = 2,
	Air = RGB(150, 130, 235),
	Decay = RGB(110, 92, 200),
	Tint = RGB(236, 232, 255),
	Saturation = 0.12,
	Sky = FROST.Sky,
	Stars = 3000,
})

local GOLDEN_NIGHT: Ambience = table.freeze({
	ClockTime = 0,
	Brightness = 2.8,
	Ambient = C(0.72, 0.58, 0.5),
	OutdoorAmbient = C(0.86, 0.68, 0.56),
	Shift = C(0.1, 0.06, 0),
	Density = 0.32,
	Haze = 2.2,
	Air = RGB(255, 176, 96),
	Decay = RGB(190, 104, 120),
	Tint = RGB(255, 240, 208),
	Saturation = 0.12,
	Sky = FROST.Sky,
	Stars = 3000,
})

local Config: AmbienceConfig = table.freeze({
	Seconds = 2,
	Stages = STAGES,
	HomeSky = DAY,
	Dusk = DUSK,
	Night = NIGHT,
	GoldenNight = GOLDEN_NIGHT,
})

return Config
