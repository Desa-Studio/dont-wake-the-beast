--!strict
-- Wonders: which beasts the whole server is told of, and the star that falls on one (spec 007, J4). The
-- rarer, the bigger: with eight players a Golden is born every 2 or 3 minutes, a Crystal every 12 and a
-- Shadow every hour.
local Beast = require(script.Parent.Parent.Types.Beast)

export type StarConfig = {
	-- A star every so many seconds of the clock all servers share: at the dawn of every other night.
	read EverySeconds: number,
	-- How far into each of those spans that dawn is.
	read DawnSeconds: number,
	-- How long before it falls everybody is told, and how much of that it crosses the sky.
	read WarnSeconds: number,
	read FlightSeconds: number,
	-- How often it is checked that its beast is still there for it.
	read CheckSeconds: number,
	-- How long the clients are told what it made of its beast.
	read TellSeconds: number,
	-- The chance of each mutation; they add up to 1.
	read Chances: { [Beast.Mutation]: number },
}

export type WondersConfig = {
	-- The mutations everybody is told of. A Golden is for who comes near.
	read Told: { [Beast.Mutation]: boolean },
	-- One that came longer ago than this is no news.
	read FreshSeconds: number,
	read Star: StarConfig,
}

local TOLD: { [Beast.Mutation]: boolean } = { Golden = false, Crystal = true, Shadow = true }
table.freeze(TOLD)

local CHANCES: { [Beast.Mutation]: number } = { Golden = 0.75, Crystal = 0.22, Shadow = 0.03 }
table.freeze(CHANCES)

local Wonders: WondersConfig = table.freeze({
	Told = TOLD,
	FreshSeconds = 5,
	Star = table.freeze({
		EverySeconds = 600,
		-- The night starts on the span and lasts 20 s.
		DawnSeconds = 20,
		WarnSeconds = 10,
		FlightSeconds = 6,
		CheckSeconds = 0.2,
		TellSeconds = 3,
		Chances = CHANCES,
	}),
})

return Wonders
