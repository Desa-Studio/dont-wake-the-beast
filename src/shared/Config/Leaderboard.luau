--!strict
-- Leaderboard: where the best Speed of each player is kept for the lists of Roblox, and how often it
-- is written there and shown (decision D140).

export type LeaderboardConfig = {
	-- Name of the OrderedDataStore, the one registered in Creator Hub. Changing it empties the lists.
	read StoreName: string,
	-- Key of a player, filled with the UserId: Roblox tells by it whose score it is, and whose data to
	-- delete when a player asks. Changing it leaves every saved score behind.
	read KeyFormat: string,
	-- The least time between two writes of one player while they stay.
	read SaveSeconds: number,
	-- How often the list of players gets the Speed of now: every client hears each change.
	read ShowSeconds: number,
	-- How long the store has to answer before it counts as one that did not.
	read AnswerSeconds: number,
	-- The highest score: from here on a number of Luau no longer tells one whole from the next.
	read MaxScore: number,
}

local Leaderboard: LeaderboardConfig = table.freeze({
	StoreName = "BestSpeed",
	KeyFormat = "Player_%d",
	SaveSeconds = 120,
	ShowSeconds = 3,
	AnswerSeconds = 30,
	MaxScore = 2 ^ 53,
})

return Leaderboard
