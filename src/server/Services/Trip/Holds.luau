--!strict
-- Holds: what stops the sleep bars of each cargo (decision D58). Every cause has a name: "zone"
-- for the own delivery zone, "calm:<userId>" for the Calm of that player. A cargo is held while it
-- has any cause, and Meters hears each time that starts or stops.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

-- What Meters hears from the holds: each cargo that starts or stops being held.
export type Hooks = {
	read changed: (session: Session) -> (),
}

-- The causes that hold one cargo, and how many they are.
type Book = { causes: { [string]: true }, count: number }

local Holds = {}

local hooks: Hooks
-- The book of each open session. No other module writes it.
local books: { [Session]: Book } = {}

-- Stores what Meters hears from the holds. Must not yield.
function Holds.init(meterHooks: Hooks)
	hooks = meterHooks
end

-- Starts the book of a session that opened: nothing holds its cargo.
function Holds.track(session: Session)
	books[session] = { causes = {}, count = 0 }
end

-- Forgets the book of a session that is closing.
function Holds.forget(session: Session)
	books[session] = nil
end

-- Whether anything holds the cargo of `session` now.
function Holds.isHeld(session: Session): boolean
	local book = books[session]
	return book ~= nil and book.count > 0
end

-- Says whether `cause` holds the cargo of `session` (`on`) or not. Saying what is already so
-- changes nothing; Meters hears when the cargo starts or stops being held.
function Holds.hold(session: Session, cause: string, on: boolean)
	local book = books[session]
	if book == nil or (book.causes[cause] ~= nil) == on then
		return
	end
	local before = book.count > 0
	book.causes[cause] = if on then true else nil
	book.count += if on then 1 else -1
	local after = book.count > 0
	if after ~= before then
		hooks.changed(session)
	end
end

return Holds
