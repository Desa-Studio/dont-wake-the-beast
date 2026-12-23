--!strict
-- SettingsSync: when the client sends the server the settings the player changed, and how long the music
-- waits for the saved ones (decision D98).

export type SettingsSyncConfig = {
	-- The first change goes at once; those of the seconds after it go together.
	read GroupSeconds: number,
	-- How long a change the server refused waits before it goes again.
	read RetrySeconds: number,
	-- How long an answer may take before the change goes again: as in Infra/Requests.
	read AnswerSeconds: number,
	-- After this many refusals or lost answers in a row it waits for the next change.
	read MaxRefusals: number,
	-- The music starts without the saved settings after this long.
	read MusicWaitSeconds: number,
}

local SettingsSync: SettingsSyncConfig = table.freeze({
	GroupSeconds = 1,
	RetrySeconds = 2,
	AnswerSeconds = 8,
	MaxRefusals = 3,
	MusicWaitSeconds = 5,
})

return SettingsSync
