--!strict
-- Session: the session of one player on the server. Context re-exports every type here under the
-- same name.
local Packages = require(script.Parent.Packages)
local Profile = require(script.Parent.Profile)

export type SessionState = "loading" | "ready" | "closing"

-- Everything that belongs to one player hangs from the session and is released by its trove.
-- Only PlayerSession writes `profile` and `state`: a session becomes ready through its `markReady`.
export type Session = {
	read player: Player,
	read userId: number,
	read trove: Packages.Trove,
	read profile: Profile.Profile?,
	read state: SessionState,
}

return {}
