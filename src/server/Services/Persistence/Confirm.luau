--!strict
-- Confirm: a save whose caller waits to know that the store kept what they wrote (decision D86). A
-- skeleton until R001-T081: it starts the save and answers whether it could, without waiting.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local Confirm = {}

-- Saves the profile of `session` with `saveNow` and answers whether the store kept data that
-- `isSaved` accepts.
function Confirm.save(
	session: Session,
	_isSaved: (saved: any) -> boolean, -- Reason: saved data, of any shape.
	saveNow: (session: Session) -> boolean
): boolean
	return saveNow(session)
end

return Confirm
