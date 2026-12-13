--!strict
-- Ledger: the coins on the pen of each player who is here (decision D63). While the player plays
-- they are an Uncollected on the clock the clients share, rewritten only on events; the profile
-- keeps the pair it saves, `uncollected` and `settledAt` in Unix time, never more than
-- CheckpointSeconds behind, so a server that stops without closing loses at most that.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Uncollected = Economy.Uncollected

-- The coins on one pen, and when the profile's pair was last written, on the server's clock.
type Book = { state: Uncollected, pairAt: number }

local Ledger = {}

local ctx: ServerContext
local wallTime: () -> number
-- The book of each session whose pen is open. No other module writes it.
local books: { [Session]: Book } = {}

-- Stores the context. Must not yield. Throws without `deps.wallTime`: when the pen was settled is
-- saved in Unix time, and no other clock means the same on the next server.
function Ledger.init(context: ServerContext)
	ctx = context
	wallTime = assert(context.deps.wallTime, "Pen needs deps.wallTime")
end

-- The time every Uncollected is measured on: the clock the clients share (decision D53).
function Ledger.now(): number
	local serverTime = ctx.deps.serverTime
	return if serverTime then serverTime() else ctx.deps.clock()
end

-- The coins on a pen that holds `value` at `at` and makes `rate` coins per second.
function Ledger.make(value: number, at: number, rate: number): Uncollected
	return table.freeze({ value = value, at = at, rate = rate })
end

-- Writes in `profile` the pair it saves: `value` coins on the pen, settled now.
local function writePair(book: Book, profile: Profile.Profile, value: number)
	profile.uncollected = value
	profile.settledAt = wallTime()
	book.pairAt = ctx.deps.clock()
end

-- Opens the book of `session`, whose `profile` just loaded and makes `rate` coins per second:
-- adds what the pen made while the player was away (with the cap of OfflineCapSeconds, and
-- nothing for a settledAt in the future) and settles the pair now. Returns what it added.
function Ledger.open(session: Session, profile: Profile.Profile, rate: number): number
	local offline = EconomyRules.offline(rate, profile.settledAt, wallTime())
	local book: Book =
		{ state = Ledger.make(profile.uncollected + offline, Ledger.now(), rate), pairAt = 0 }
	books[session] = book
	writePair(book, profile, book.state.value)
	ctx.PlayerStateSync.set(session, "uncollected", book.state)
	return offline
end

-- Whether the book of `session` is open.
function Ledger.isOpen(session: Session): boolean
	return books[session] ~= nil
end

-- The coins on the pen of `session` as a function of time. Throws when its book is not open.
function Ledger.stateOf(session: Session): Uncollected
	return assert(books[session], "Ledger: the book of this session is not open").state
end

-- Makes `state` the coins on the pen of `session`, writes the pair in `profile` and tells the
-- client. `state` has to be settled now: its value is what the pen holds at this moment.
function Ledger.write(session: Session, profile: Profile.Profile, state: Uncollected)
	local book = assert(books[session], "Ledger: the book of this session is not open")
	book.state = state
	writePair(book, profile, state.value)
	ctx.PlayerStateSync.set(session, "uncollected", state)
end

-- Brings the pair of `profile` up to now when CheckpointSeconds passed since it was last written,
-- without touching the session's coins or telling the client.
function Ledger.checkpoint(session: Session, profile: Profile.Profile)
	local book = books[session]
	if book and ctx.deps.clock() - book.pairAt >= EconomyConfig.CheckpointSeconds then
		writePair(book, profile, EconomyRules.accrued(book.state, Ledger.now()))
	end
end

-- Settles the pair of `profile` for the last time, at the rate the pen made until now, and closes
-- the book of `session`. Nothing here can throw, so the book always closes.
function Ledger.close(session: Session, profile: Profile.Profile?)
	local book = books[session]
	books[session] = nil
	if book and profile then
		writePair(book, profile, EconomyRules.accrued(book.state, Ledger.now()))
	end
end

return Ledger
