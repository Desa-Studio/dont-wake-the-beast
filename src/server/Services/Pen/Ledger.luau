--!strict
-- Ledger: the coins on the pen of each player who is here (decision D63). While the player plays
-- they are an Uncollected on the clock the clients share, rewritten only on events; the profile
-- keeps the pair it saves, `uncollected` and `settledAt` in Unix time, never more than
-- CheckpointSeconds behind. After a server that stops without closing, what the pen made since the last
-- save comes back as an absence, with its most.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Uncollected = Economy.Uncollected

-- What an absence made without passes, the factor it is paid with so far, and the rest the client is told.
type Absence = {
	read base: number,
	read factor: number,
	read seconds: number,
	read isMost: boolean,
}

-- The coins on one pen, when the profile's pair was last written, on the server's clock, and the
-- absence to complete, while not every pass of the player is known.
type Book = { state: Uncollected, pairAt: number, absence: Absence? }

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

-- Opens the book of `session`, whose `profile` just loaded and makes `rate` coins per second, the
-- `factor` of its passes in it: adds what the pen made while the player was away (EconomyRules.awayMost
-- at most, and nothing for a settledAt in the future) and settles the pair now. What was already on the
-- pen stays whole. Returns what it added and how long the player was away.
function Ledger.open(
	session: Session,
	profile: Profile.Profile,
	rate: number,
	factor: number
): Economy.Absence
	local now = wallTime()
	local offline = EconomyRules.offline(rate, profile.settledAt, now, profile.rebirths, factor)
	local most = EconomyRules.awayMost(rate, profile.rebirths, factor)
	local seconds = EconomyRules.away(profile.settledAt, now)
	local state = Ledger.make(profile.uncollected + offline, Ledger.now(), rate)
	local book: Book = { state = state, pairAt = 0, absence = nil }
	books[session] = book
	writePair(book, profile, book.state.value)
	ctx.PlayerStateSync.set(session, "uncollected", book.state)
	return { coins = offline, seconds = seconds, isMost = offline > 0 and offline >= most }
end

-- What the client is told of `absence`, until `isLast` with more that may come.
local function tell(absence: Absence, isLast: boolean): Economy.Absence
	return {
		coins = absence.base * absence.factor,
		seconds = absence.seconds,
		isMost = absence.isMost,
		isPartial = if isLast then nil else true,
	}
end

-- Remembers that the absence of `session` was paid as `paid` says with `factor`, before every pass of its
-- player was known. Returns what the client is told of it meanwhile.
function Ledger.owe(session: Session, paid: Economy.Absence, factor: number): Economy.Absence
	local book = books[session]
	if book == nil or paid.coins <= 0 then
		return paid
	end
	local absence: Absence = {
		base = paid.coins / factor,
		factor = factor,
		seconds = paid.seconds,
		isMost = paid.isMost,
	}
	book.absence = absence
	return tell(absence, false)
end

-- What the absence of `session` still gets now that it is worth `factor`, only what was not paid yet, and what
-- the client is told of it then; nil when nothing is owed. With `isLast` nothing more is owed of it.
function Ledger.takeOwed(
	session: Session,
	factor: number,
	isLast: boolean
): (number, Economy.Absence?)
	local book = books[session]
	local before = if book then book.absence else nil
	if book == nil or before == nil then
		return 0, nil
	end
	local after: Absence = {
		base = before.base,
		factor = math.max(before.factor, factor),
		seconds = before.seconds,
		isMost = before.isMost,
	}
	book.absence = if isLast then nil else after
	return before.base * (after.factor - before.factor), tell(after, isLast)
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
	if book and book.absence then
		-- The player left before every pass was read: what the rest would add is not paid.
		Log.count("Pen", "absence_incomplete")
	end
end

return Ledger
