--!strict
-- Holds: what stops the sleep bars of each cargo (decision D58). Every cause has a name: "zone"
-- for the own delivery zone, "calm:<userId>" for the Calm of that player. A cargo is held while it
-- has any cause, and Meters hears each time that starts or stops. Each cause also counts the
-- seconds in which it alone held the cargo: what a Calm that did not complete gives back is only
-- that (closes the gap of decision D59).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

-- What Meters gives the holds: the clock the bars use, and what to do each time a cargo starts or
-- stops being held.
export type Hooks = {
	read now: () -> number,
	read changed: (session: Session) -> (),
}

-- The causes that hold one cargo, each with the seconds it alone held it; how many they are; and,
-- while there is only one, which and since when.
type Book = {
	causes: { [string]: number },
	count: number,
	sole: string?,
	since: number,
}

local Holds = {}

local hooks: Hooks
-- The book of each open session. No other module writes it.
local books: { [Session]: Book } = {}

-- Adds to the cause that alone holds the cargo of `book`, if one does, the seconds until `now`.
local function credit(book: Book, now: number)
	local sole = book.sole
	if sole then
		book.causes[sole] += math.max(0, now - book.since)
		book.since = now
	end
end

-- Puts `cause` on the cargo of `session` or takes it off at `now`, and tells Meters when the cargo
-- starts or stops being held.
local function change(session: Session, book: Book, cause: string, on: boolean, now: number)
	local before = book.count > 0
	credit(book, now)
	book.causes[cause] = if on then 0 else nil
	book.count += if on then 1 else -1
	book.sole = nil
	if book.count == 1 then
		book.sole = next(book.causes)
		book.since = now
	end
	if (book.count > 0) ~= before then
		hooks.changed(session)
	end
end

-- Stores what Meters gives the holds. Must not yield.
function Holds.init(meterHooks: Hooks)
	hooks = meterHooks
end

-- Starts the book of a session that opened: nothing holds its cargo.
function Holds.track(session: Session)
	books[session] = { causes = {}, count = 0, sole = nil, since = 0 }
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
-- changes nothing.
function Holds.hold(session: Session, cause: string, on: boolean)
	local book = books[session]
	if book == nil or (book.causes[cause] ~= nil) == on then
		return
	end
	change(session, book, cause, on, hooks.now())
end

-- Takes `cause` off the cargo of `session` and returns the seconds in which it alone held it; 0
-- for a cause that was not holding it.
function Holds.release(session: Session, cause: string): number
	local book = books[session]
	if book == nil or book.causes[cause] == nil then
		return 0
	end
	local now = hooks.now()
	credit(book, now)
	local alone = book.causes[cause]
	change(session, book, cause, false, now)
	return alone
end

return Holds
