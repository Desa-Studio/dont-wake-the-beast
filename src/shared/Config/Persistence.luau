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
	-- server that crashed (ProfileStore: FIRST_LOAD_REPEAT 5 s + SESSION_STEAL 40 s), and a
	-- shorter attempt would start that wait again every time.
	read LoadAttemptSeconds: number,
	read LoadFailedMessage: string,
	-- Shown when the store ends a player's profile session by itself: another server opened the
	-- profile, or this server is closing.
	read SessionEndedMessage: string,
}

local Persistence: PersistenceConfig = table.freeze({
	StoreName = "PlayerProfiles",
	KeyFormat = "Player_%d",
	LoadAttempts = 3,
	LoadAttemptSeconds = 60,
	LoadFailedMessage = "We couldn't load your data. Your progress is safe. Please rejoin.",
	SessionEndedMessage = "Your session on this server ended. Your progress is safe. Please rejoin.",
})

return Persistence
