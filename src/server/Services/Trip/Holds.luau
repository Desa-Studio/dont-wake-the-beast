--!strict
-- Holds: what stops the sleep bars of each cargo (decision D58). Every cause has a name: "zone"
-- for the own delivery zone, "calm:<userId>" for the Calm of that player and "escape" for the
-- escape window. A cargo is held while it has any cause, and Meters hears each time that starts or
-- stops.
-- A cause leaves paid (the zone, a Calm that completed) or unpaid (a Calm that did not complete).
-- A second of hold is free when any cause that held it leaves paid; a second whose causes all
-- leave unpaid is owed, and the last of them to leave gives it back (closes the gap of D59: two
-- Calms cancelled in turns never keep a bar stopped for free).
-- A cause may be quiet, as the Calm of a help that says nothing (HelpQuiet): it holds the cargo the same, and who
-- carries it goes on seeing the bars fall, which is where they will be if it leaves unpaid (spec 012, AM).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Context = require(ReplicatedStorage.Shared.Types.Context)

type Session = Context.Session

-- What Meters gives the holds: the clock the bars use, and what to do each time a cargo starts or
-- stops being held.
export type Hooks = {
	read now: () -> number,
	read changed: (session: Session) -> (),
}

-- Seconds of hold not settled yet, and the causes that held the cargo during them.
type Span = { seconds: number, causes: { string } }

-- The causes that hold one cargo, how many they are and how many of them are quiet; since when the holds were
-- last counted; and the seconds not settled yet, one span per set of causes.
type Book = {
	causes: { [string]: "loud" | "quiet" },
	count: number,
	quiet: number,
	since: number,
	spans: { [string]: Span },
}

local Holds = {}

local hooks: Hooks
-- The book of each open session. No other module writes it.
local books: { [Session]: Book } = {}

-- The key of the span of `causes`: the same set always gives the same key.
local function keyOf(causes: { string }): string
	table.sort(causes)
	return table.concat(causes, "|")
end

-- Adds `seconds` held by `causes` to `spans`.
local function addSpan(spans: { [string]: Span }, causes: { string }, seconds: number)
	local key = keyOf(causes)
	local span = spans[key]
	if span then
		span.seconds += seconds
	else
		spans[key] = { seconds = seconds, causes = causes }
	end
end

-- Counts the seconds since the last count as held by the causes the cargo of `book` has now.
local function count(book: Book, now: number)
	local seconds = now - book.since
	book.since = now
	if book.count == 0 or seconds <= 0 then
		return
	end
	local causes = {}
	for cause in book.causes do
		table.insert(causes, cause)
	end
	addSpan(book.spans, causes, seconds)
end

-- Puts `cause` on the cargo of `session`, as `kind` says, or takes it off when that is nil. Tells Meters when the
-- cargo starts or stops being held, or being so only by quiet causes, and when one of those leaves others. The
-- holds must be counted up to now.
local function change(session: Session, book: Book, cause: string, kind: ("loud" | "quiet")?)
	local wasHeld, wasQuiet = book.count > 0, book.quiet == book.count
	local isQuiet = (kind or book.causes[cause]) == "quiet"
	local step = if kind then 1 else -1
	book.causes[cause] = kind
	book.count += step
	book.quiet += if isQuiet then step else 0
	-- What the bars show while only quiet causes hold them changes with each one that leaves, too.
	local isLess = kind == nil and book.count > 0 and book.quiet == book.count
	if (book.count > 0) ~= wasHeld or (book.quiet == book.count) ~= wasQuiet or isLess then
		hooks.changed(session)
	end
end

-- Takes `cause` out of every span of `book`: when `paid`, its spans are free; when not, the spans it
-- alone held are owed. Returns the seconds owed.
local function settle(book: Book, cause: string, paid: boolean): number
	local owed = 0
	local spans = {}
	for _, span in book.spans do
		local at = table.find(span.causes, cause)
		if at == nil then
			addSpan(spans, span.causes, span.seconds)
		elseif not paid then
			table.remove(span.causes, at)
			if #span.causes == 0 then
				owed += span.seconds
			else
				addSpan(spans, span.causes, span.seconds)
			end
		end
	end
	book.spans = spans
	return owed
end

-- Stores what Meters gives the holds. Must not yield.
function Holds.init(meterHooks: Hooks)
	hooks = meterHooks
end

-- Starts the book of a session that opened: nothing holds its cargo.
function Holds.track(session: Session)
	books[session] = { causes = {}, count = 0, quiet = 0, since = 0, spans = {} }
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

-- The seconds the bars of `session` would lose if what holds them left unpaid now, while only quiet causes do;
-- nil when nothing holds them or something else does too.
function Holds.quietSeconds(session: Session): number?
	local book = books[session]
	if book == nil or book.count == 0 or book.quiet < book.count then
		return nil
	end
	local seconds = hooks.now() - book.since
	for _, span in book.spans do
		seconds += span.seconds
	end
	return seconds
end

-- Whether the cargo of `session` is held by what keeps every beast asleep wherever its player goes, the
-- night or a calmed giant, and not only by its zone or by a Calm.
function Holds.isDeep(session: Session): boolean
	local book = books[session]
	for cause in if book then book.causes else {} do
		if cause ~= "zone" and string.match(cause, "^calm:") == nil then
			return true
		end
	end
	return false
end

-- Whether something but a Calm holds the cargo of `session`: its beasts were not about to wake up.
function Holds.isSafe(session: Session): boolean
	local book = books[session]
	return Holds.isDeep(session) or (book ~= nil and book.causes.zone ~= nil)
end

-- Says whether `cause` holds the cargo of `session` (`on`) or not. Saying what is already so
-- changes nothing. A cause taken off this way leaves paid: every second it held is free.
function Holds.hold(session: Session, cause: string, on: boolean)
	local book = books[session]
	if book == nil or (book.causes[cause] ~= nil) == on then
		return
	end
	count(book, hooks.now())
	if not on then
		settle(book, cause, true)
	end
	change(session, book, cause, if on then "loud" else nil)
end

-- Puts `cause`, which nothing did yet, on the cargo of `session` without showing it to who carries it.
function Holds.holdQuietly(session: Session, cause: string)
	local book = books[session]
	if book and book.causes[cause] == nil then
		count(book, hooks.now())
		change(session, book, cause, "quiet")
	end
end

-- Takes `cause` off the cargo of `session` unpaid, and returns the seconds now owed: those it held
-- with no other cause, or only with causes that already left unpaid. 0 for a cause that was not
-- holding it.
function Holds.release(session: Session, cause: string): number
	local book = books[session]
	if book == nil or book.causes[cause] == nil then
		return 0
	end
	count(book, hooks.now())
	local owed = settle(book, cause, false)
	change(session, book, cause, nil)
	return owed
end

return Holds
