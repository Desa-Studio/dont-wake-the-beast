--!strict
-- Analytics: the name of the currency in the economy events, how long collects are added up before one event
-- carries them all (decision D91), and how much of the limit of Roblox each player may use (spec 011, AD).

export type AnalyticsConfig = {
	read Currency: string,
	read BatchSeconds: number,
	-- The most events of one player in a minute; what is over it is not sent. Roblox takes 120 a minute and 20
	-- more per player, and then drops those of everybody: with this many, eight players do not get there.
	read MostPerMinute: number,
	-- For how long after a mother or a lost beast it counts as what a player was at when they left.
	read StruckSeconds: number,
}

local Analytics: AnalyticsConfig = table.freeze({
	Currency = "Coins",
	BatchSeconds = 60,
	MostPerMinute = 35,
	StruckSeconds = 60,
})

return Analytics
