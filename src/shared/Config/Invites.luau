--!strict
-- Invites: what bringing a friend gives and when the game offers it (spec 007, I1). It pays in Second
-- Chances and neither in coins nor in Speed, so that no friend brings a rebirth forward.

export type InvitesConfig = {
	-- What each of the two gets, and how many friends count for one player in a lifetime.
	read Chances: number,
	read MaxFriends: number,
	-- The offer shows this many seconds after something good, once its party is over; it is given up after
	-- `GiveUpSeconds` without a quiet moment, until the next good thing. It stays `ShowSeconds`.
	read WaitSeconds: number,
	read GiveUpSeconds: number,
	read ShowSeconds: number,
	-- How often the client looks whether the moment came.
	read LookSeconds: number,
	-- How long who refused to say whether the player may invite is left alone.
	read RetrySeconds: number,
}

local Invites: InvitesConfig = table.freeze({
	Chances = 1,
	MaxFriends = 10,
	WaitSeconds = 7,
	GiveUpSeconds = 60,
	ShowSeconds = 12,
	LookSeconds = 0.5,
	RetrySeconds = 60,
})

return Invites
