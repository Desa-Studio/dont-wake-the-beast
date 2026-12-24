--!strict
-- Acts: what the other players see each one do with their hands: the attribute `Act` of the Player says
-- `capture` or `calm` while they do. Only for the client that draws it (Controllers/Poses): the server
-- never reads it. It is written when one starts and ends, and a capture shows over a Calm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

export type Act = "capture" | "calm"

local ATTRIBUTE = "Act"

local Acts = {}

-- What each session does now. No other module writes it.
local doing: { [Act]: { [Session]: true } } = { capture = {}, calm = {} }

local function show(session: Session)
	local act: Act? = if doing.capture[session]
		then "capture"
		elseif doing.calm[session] then "calm"
		else nil
	session.player:SetAttribute(ATTRIBUTE, act)
end

-- The player of `session` starts to do `act`.
function Acts.start(session: Session, act: Act)
	if not doing[act][session] then
		doing[act][session] = true
		show(session)
	end
end

-- The player of `session` does not do `act` any more, if they did.
function Acts.stop(session: Session, act: Act)
	if doing[act][session] then
		doing[act][session] = nil
		show(session)
	end
end

return Acts
