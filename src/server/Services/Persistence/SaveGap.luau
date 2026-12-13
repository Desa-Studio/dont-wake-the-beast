--!strict
-- SaveGap: when each session last saved and which ones have one save left pending (decision D75).
-- Persistence asks it whether a save may go at once and makes the pending ones it hands back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local NONE: { Session } = {}
table.freeze(NONE)

local SaveGap = {}

-- When each session last saved, on the server clock, and the sessions with a save left pending.
-- Only Persistence, through this module, writes them.
local lastSaves: { [Session]: number } = {}
local pending: { [Session]: true } = {}

-- Notes that `session` saved at `now`; that save took along the one left pending.
function SaveGap.saved(session: Session, now: number)
	lastSaves[session] = now
	pending[session] = nil
end

-- Whether a save of `session` may go at `now`: it never saved, or did SaveGapSeconds ago or more.
function SaveGap.open(session: Session, now: number): boolean
	local last = lastSaves[session]
	return last == nil or now - last >= Config.SaveGapSeconds
end

-- Leaves one save of `session` pending; asking again inside the gap still leaves one.
function SaveGap.defer(session: Session)
	pending[session] = true
end

-- Forgets the saves of `session`, which is closing or whose profile session ended: the store
-- saves it then. Persistence calls it at both, so no entry outlives the session.
function SaveGap.forget(session: Session)
	lastSaves[session] = nil
	pending[session] = nil
end

-- Takes out, and returns, the pending saves that may go at `now`. A session that is no longer ready
-- (the store ended its profile session, decision D68) has nothing left to save and is dropped.
function SaveGap.due(now: number): { Session }
	if next(pending) == nil then
		-- The usual frame: nothing waits, and nothing is allocated.
		return NONE
	end
	local due = {}
	for session in pending do
		if session.state ~= "ready" then
			pending[session] = nil
		elseif SaveGap.open(session, now) then
			pending[session] = nil
			table.insert(due, session)
		end
	end
	return due
end

return SaveGap
