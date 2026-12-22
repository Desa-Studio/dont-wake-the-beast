--!strict
-- Persistence: where profiles are saved, how hard a load is tried and what a player reads when
-- the server has to send them out.

export type PersistenceConfig = {
	-- Name of the DataStore. Changing it leaves every saved profile behind.
	read StoreName: string,
	-- Key of a profile, filled with the UserId: Roblox finds a user's data by it when that user
	-- asks for deletion. Changing it leaves every saved profile behind.
	read KeyFormat: string,
	read LoadAttempts: number,
	-- How long one attempt may take. The store needs up to 45 s to take over the session of a
	-- server that crashed (ProfileStore: FIRST_LOAD_REPEAT 5 s + SESSION_STEAL 40 s); 45 s more of
	-- margin, so an attempt does not start that wait again (D68).
	read LoadAttemptSeconds: number,
	-- How long to wait before the next attempt when one came back without a profile before its
	-- time: the store failed at once, and asking again right away would likely fail the same way.
	read LoadRetrySeconds: number,
	read LoadFailedMessage: string,
	-- Shown when the store ends a player's profile session because this server is closing: the
	-- store saved it on the way out (D41, D68).
	read ServerClosingMessage: string,
	-- Shown when the store ends a player's profile session for any other reason, usually another
	-- server opening the profile: what was done since the last save stays behind (D68).
	read SessionMovedMessage: string,
	-- The least time between two saves that saveSoon makes for one session; a save asked for sooner
	-- waits until then (D75). DataStore documents no write frequency per key, only 4 MB per minute
	-- per key: a profile saved every 6 s stays far below it.
	read SaveGapSeconds: number,
	-- How long saveConfirmed waits for the store to say it saved before it saves again, and how many
	-- saves it starts before it gives up: 45 s in all (D86).
	read ConfirmSeconds: number,
	read ConfirmAttempts: number,
}

local Persistence: PersistenceConfig = table.freeze({
	StoreName = "PlayerProfiles",
	KeyFormat = "Player_%d",
	LoadAttempts = 3,
	LoadAttemptSeconds = 90,
	LoadRetrySeconds = 5,
	LoadFailedMessage = "We couldn't load your data. Your progress is safe. Please rejoin.",
	ServerClosingMessage = "Your session on this server ended. Your progress is safe. Please rejoin.",
	-- Proposal pending the user's approval (question 3 of plan-s3.md); change it only here.
	SessionMovedMessage = "Your game was opened on another server. Please rejoin.",
	SaveGapSeconds = 6,
	ConfirmSeconds = 15,
	ConfirmAttempts = 3,
})

return Persistence
