--!strict
-- SaveGap: when each session last saved and which ones have one save left pending (decision D75).
-- Persistence asks it whether a save may go at once and hands it the save that makes the pending ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local SCOPE = "Persistence"
local NONE: { Session } = {}
table.freeze(NONE)

local SaveGap = {}

-- Why a save is pending: somebody asked for it, or the last one was not written.
type Reason = "asked" | "failed"

-- When each session last saved, on the server clock, the sessions with a save left pending and how
-- many calls to saveConfirmed run for each. Only Persistence, through this module, writes them.
local lastSaves: { [Session]: number } = {}
local pending: { [Session]: Reason } = {}
local confirming: { [Session]: number } = {}

-- Notes that a save of `session` starts at `now`; it takes along the one left pending.
function SaveGap.started(session: Session, now: number)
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
	pending[session] = "asked"
end

-- Notes that saveConfirmed starts to wait for a save of `session`: it makes again the ones that fail,
-- so the loop does not, until `confirmed` ends the wait.
function SaveGap.confirm(session: Session)
	confirming[session] = (confirming[session] or 0) + 1
end

-- Notes the end of one wait of saveConfirmed, whatever it answered. A save that failed after its last
-- one is still pending, and goes with the loop.
function SaveGap.confirmed(session: Session)
	local count = (confirming[session] or 0) - 1
	confirming[session] = if count > 0 then count else nil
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
	for session, reason in pending do
		if session.state ~= "ready" then
			pending[session] = nil
		elseif reason == "failed" and confirming[session] then
			continue
		elseif SaveGap.open(session, now) then
			pending[session] = nil
			table.insert(due, session)
		end
	end
	return due
end

-- Notes at `now` that a save of `session` was not written: it is counted, and made again when another
-- gap ends, because what it was asked for is not saved yet. However many fail, one is left pending.
function SaveGap.failed(session: Session, now: number)
	Log.count(SCOPE, "save_failed")
	if session.state == "ready" then
		lastSaves[session] = now
		pending[session] = pending[session] or "failed"
	end
end

-- Makes with `save` each pending save whose gap ended at `now`: the loop of Persistence. Each one
-- runs on its own: the others still go when one throws.
function SaveGap.flush(now: number, save: (session: Session) -> boolean)
	debug.profilebegin(SCOPE)
	for _, session in SaveGap.due(now) do
		local ok, saved = pcall(save, session)
		if not ok then
			Log.warn(SCOPE, `the save of user {session.userId} failed: {tostring(saved)}`)
			SaveGap.failed(session, now)
		elseif not saved then
			Log.count(SCOPE, "save_failed")
		end
	end
	debug.profileend()
end

return SaveGap
