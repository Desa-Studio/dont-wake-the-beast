--!strict
-- Wonders: which beasts the whole server is told of, and the star that falls on one (spec 007, J4). The
-- rarer, the bigger: with eight players a Golden is born every 2 or 3 minutes, a Crystal every 12 and a
-- Shadow every hour.
local Beast = require(script.Parent.Parent.Types.Beast)

export type StarConfig = {
	-- A star at the dawn of one of every so many nights (Rules/NightRules), once it is day.
	read EveryNights: number,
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

-- A Legendary asleep.
export type ColossusConfig = {
	-- How many times its size it is drawn, and how long it takes to go back to it.
	read Times: number,
	read ShrinkSeconds: number,
	-- How many studs of the reach of a capture are left outside of its narrow side: half a player.
	read Clear: number,
}

export type WondersConfig = {
	-- The mutations everybody is told of. A Golden is for who comes near.
	read Told: { [Beast.Mutation]: boolean },
	-- One that came longer ago than this is no news.
	read FreshSeconds: number,
	read Star: StarConfig,
	read Colossus: ColossusConfig,
}

local TOLD: { [Beast.Mutation]: boolean } = { Golden = false, Crystal = true, Shadow = true }
table.freeze(TOLD)

local CHANCES: { [Beast.Mutation]: number } = { Golden = 0.75, Crystal = 0.22, Shadow = 0.03 }
table.freeze(CHANCES)

local Wonders: WondersConfig = table.freeze({
	Told = TOLD,
	FreshSeconds = 5,
	Star = table.freeze({
		EveryNights = 2,
		WarnSeconds = 10,
		FlightSeconds = 6,
		CheckSeconds = 0.2,
		TellSeconds = 3,
		Chances = CHANCES,
	}),
	Colossus = table.freeze({ Times = 2, ShrinkSeconds = 0.3, Clear = 1 }),
})

return Wonders
