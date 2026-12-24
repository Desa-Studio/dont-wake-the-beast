--!strict
-- Weather: when each stage of the map has its weather and which one (spec 007, W1). Rules/WeatherRules
-- reads it against the clock of the servers; how each one looks is in Config/WeatherLooks.

export type Kind = "Shower" | "Rain" | "Sandstorm" | "Blizzard" | "Ashfall"

export type WeatherConfig = {
	read Kinds: { [string]: Kind },
	-- The stages in the order they take their turns, never a neighbour after a neighbour, so that nobody
	-- walks out of one weather into the next.
	read Order: { string },
	-- When the first turn of a night starts, in seconds from its fall, how many there are until the next
	-- one and how long each lasts, with its way in and out. They fit between the dawn of a Long Nap and
	-- the warning of the next night.
	read FirstSeconds: number,
	read Turns: number,
	read LastsSeconds: number,
	read FadeSeconds: number,
}

local KINDS: { [string]: Kind } = {
	Meadow = "Shower",
	Swamp = "Rain",
	Canyon = "Sandstorm",
	Frost = "Blizzard",
	Volcano = "Ashfall",
}
table.freeze(KINDS)

local Weather: WeatherConfig = table.freeze({
	Kinds = KINDS,
	Order = table.freeze({ "Meadow", "Canyon", "Volcano", "Swamp", "Frost" }),
	FirstSeconds = 44,
	Turns = 4,
	LastsSeconds = 60,
	FadeSeconds = 4,
})

return Weather
