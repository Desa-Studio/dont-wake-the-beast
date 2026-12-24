--!strict
-- WeatherLooks: how each weather looks (spec 007, W1): the light it lays over that of its stage and what
-- falls, blows or splashes round the player. Controllers/WeatherView draws it. The textures ship inside
-- Roblox. No weather may hide the way, a pothole or a beast nearer than 60 studs: what is big and soft is
-- born farther than that.
local Weather = require(script.Parent.Weather)
local Dry = require(script.Dry)
local Kit = require(script.Kit)
local Wet = require(script.Wet)

export type Layer = Kit.Layer
export type Look = Kit.Look

-- The bow at the end of a stage: its middle on the ground, half its width, how high and how wide it is.
export type Rainbow = {
	read Stage: string,
	read Middle: Vector3,
	read Radius: number,
	read Height: number,
	read Band: number,
	read Colors: { Color3 },
	-- The least transparency of a band.
	read Through: number,
	-- How long into the weather it comes out, and how long it takes.
	read AfterSeconds: number,
	read RiseSeconds: number,
}

export type WeatherLooksConfig = {
	read Looks: { [Weather.Kind]: Look },
	read Rainbow: Rainbow,
	-- The most particles alive at once from all the layers of a weather.
	read MaxAlive: number,
	-- What is left of it while the player carries a beast, and of its layers with the effects at their
	-- lowest.
	read CarryingShare: number,
	read LowShare: number,
	-- The least time from none of it to all of it: what a gate between sun and blizzard takes.
	read CrossSeconds: number,
	-- How far ahead of the camera it is born round the player and far away.
	read AheadStuds: number,
	read FarStuds: number,
}

local RGB = Color3.fromRGB

local LOOKS: { [Weather.Kind]: Look } = {
	Shower = Wet.Shower,
	Rain = Wet.Rain,
	Sandstorm = Dry.Sandstorm,
	Blizzard = Dry.Blizzard,
	Ashfall = Dry.Ashfall,
}
table.freeze(LOOKS)

local RAINBOW: Rainbow = table.freeze({
	Stage = "Meadow",
	Middle = Vector3.new(0, -10, -440),
	Radius = 150,
	Height = 130,
	Band = 6,
	Colors = table.freeze({
		RGB(255, 92, 92),
		RGB(255, 170, 70),
		RGB(255, 236, 96),
		RGB(110, 226, 120),
		RGB(92, 176, 255),
		RGB(176, 120, 255),
	}),
	Through = 0.45,
	AfterSeconds = 14,
	RiseSeconds = 3,
})

local Config: WeatherLooksConfig = table.freeze({
	Looks = LOOKS,
	Rainbow = RAINBOW,
	MaxAlive = 120,
	CarryingShare = 0.5,
	LowShare = 0.25,
	CrossSeconds = 2,
	AheadStuds = 24,
	FarStuds = 95,
})

return Config
