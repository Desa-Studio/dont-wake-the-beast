--!strict
-- Analytics: the name of the currency in the economy events, how long collects are added up before one event
-- carries them all (decision D91), and how much of the limit of Roblox each player may use (spec 011, AD).

export type AnalyticsConfig = {
	read Currency: string,
	read BatchSeconds: number,
	-- How many events of one player went out in the last minute, whatever they were, when no more of each worth do:
	-- those that cost nothing to repeat stop first, and those of the first questions of a day last
	-- (Rules/AnalyticsMap.worthOf). Roblox takes 120 a minute and 20 more per player, and then drops those of
	-- everybody: with `Key` of each, eight players do not go over it.
	read MostPerMinute: { read Key: number, read Usual: number, read Spare: number },
	-- For how long after a mother or a lost beast it counts as what a player was at when they left.
	read StruckSeconds: number,
}

local Analytics: AnalyticsConfig = table.freeze({
	Currency = "Coins",
	BatchSeconds = 60,
	MostPerMinute = table.freeze({ Key = 35, Usual = 28, Spare = 14 }),
	StruckSeconds = 60,
})

return Analytics
