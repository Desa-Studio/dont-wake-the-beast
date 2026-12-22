--!strict
-- Escape: the window in which a player can save a valuable beast that woke up (decision D89) and
-- the bar of the first beast of the tutorial, which never empties (decision D90). A skeleton until
-- R001-T077: nothing holds a beast that wakes up, as in decision D32.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

local Escape = {}

-- Stores the context. Must not yield.
function Escape.init(_context: Context.ServerContext) end

-- A bar in the arms of `session`, or the cage of its cart, is at 0. True when the cargo stays for
-- now.
function Escape.onEmpty(_session: Session): boolean
	return false
end

-- Puts the cargo of `session` back to sleep if its window is open; false when it is not.
function Escape.rescue(_session: Session): boolean
	return false
end

-- Turns on or off the protection of the cargo of `session`, which ends with the trip.
function Escape.protect(_session: Session, _on: boolean) end

return Escape
