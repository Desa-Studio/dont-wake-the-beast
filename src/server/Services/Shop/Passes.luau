--!strict
-- Passes: which passes each player has now (decision D87). They are read from Roblox, never saved:
-- when the player joins, every PassCheckSeconds and at once when a prompt closes as bought. A read
-- that fails keeps what was known and is tried again soon. That close comes from the client, so it is
-- a hint: it lends the pass for PassGraceSeconds, once, while the reads still say no.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)

type Session = Context.Session
type PassKey = ShopTypes.PassKey

-- What is known of one pass of one player. `graceUntil` is set while the pass is lent, and `wasLent`
-- until a read says it is theirs. `cameWith`: the first read said yes, with no purchase before it.
type Entry = {
	isOwned: boolean,
	isRead: boolean,
	wasHinted: boolean,
	wasLent: boolean,
	cameWith: boolean,
	isReading: boolean,
	isFailing: boolean,
	nextAt: number,
	graceUntil: number?,
}

-- The passes for sale of one session, and whether each was read at least once.
type Book = { entries: { [PassKey]: Entry }, isKnown: boolean }

local SCOPE = "Shop"

local Passes = {}

local ctx: Context.ServerContext
-- What to do when the passes of a session changed, or when all of them are known.
local changed: (session: Session) -> ()
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- By session. No other module writes it.
local books: { [Session]: Book } = {}

-- Stores the context and what to do with a change. Must not yield.
function Passes.init(context: Context.ServerContext, onChanged: (session: Session) -> ())
	ctx = context
	changed = onChanged
end

-- Tells of a change in `book`: `hasChanged`, or that its last pass was just read.
local function report(session: Session, book: Book, hasChanged: boolean)
	local isKnown = true
	for _, entry in book.entries do
		isKnown = isKnown and entry.isRead
	end
	local isNews = hasChanged or (isKnown and not book.isKnown)
	book.isKnown = isKnown
	if isNews then
		changed(session)
	end
end

-- Takes the answer of a read. A no does not take away a pass still lent.
local function take(entry: Entry, isOwned: boolean)
	local graceUntil = entry.graceUntil
	if not entry.isRead then
		entry.cameWith = isOwned and not entry.wasHinted
	end
	entry.isRead = true
	entry.wasLent = entry.wasLent and not isOwned
	if isOwned or graceUntil == nil or ctx.deps.clock() >= graceUntil then
		entry.isOwned = isOwned
		entry.graceUntil = nil
	end
end

-- Leaves the next read of `entry` for `seconds` from now, unless one was asked for sooner.
local function wait(entry: Entry, seconds: number)
	entry.nextAt = math.min(entry.nextAt, ctx.deps.clock() + seconds)
end

-- Reads `key` once from Roblox. Yields.
local function read(session: Session, book: Book, key: PassKey, entry: Entry)
	local marketplace = assert(ctx.deps.marketplace, "Passes: a pass for sale without marketplace")
	entry.isReading = true
	-- A hint that comes during the read asks for another one, by setting an earlier time.
	entry.nextAt = math.huge
	local ok, answer = pcall(marketplace.ownsPass, session.player, key)
	entry.isReading = false
	-- The player may have left meanwhile.
	if books[session] ~= book then
		return
	end
	if ok then
		local wasOwned = entry.isOwned
		take(entry, answer == true)
		entry.isFailing = false
		wait(entry, if entry.graceUntil then Config.PassRetrySeconds else Config.PassCheckSeconds)
		report(session, book, entry.isOwned ~= wasOwned)
	else
		wait(entry, Config.PassRetrySeconds)
		Log.count(SCOPE, "pass_read_failed")
		-- A run of failures is one problem, told once.
		if not entry.isFailing then
			Log.warn(SCOPE, `cannot read {key} of {session.userId}: {tostring(answer)}`)
		end
		entry.isFailing = true
	end
end

-- Reads every pass of `book` that is due, each in its own thread.
local function readDue(session: Session, book: Book)
	local now = ctx.deps.clock()
	for key, entry in book.entries do
		if not entry.isReading and now >= entry.nextAt then
			task.spawn(read, session, book, key, entry)
		end
	end
end

-- Starts the loop that reads the passes again.
function Passes.start()
	connections:Connect(ctx.deps.frame, function()
		debug.profilebegin("Passes")
		for session, book in books do
			if session.state ~= "closing" then
				readDue(session, book)
			end
		end
		debug.profileend()
	end)
end

-- Reads the passes of a session that opened, before its profile loads. A pass that is not for sale
-- counts as read and not owned.
function Passes.track(session: Session)
	local book: Book = { entries = {}, isKnown = false }
	for _, key in ShopTypes.PassKeys do
		if ctx.Shop.isForSale(key) then
			book.entries[key] = {
				isOwned = false,
				isRead = false,
				wasHinted = false,
				wasLent = false,
				cameWith = false,
				isReading = false,
				isFailing = false,
				nextAt = 0,
				graceUntil = nil,
			}
		end
	end
	books[session] = book
	readDue(session, book)
	report(session, book, false)
end

-- Forgets the passes of a session that is closing.
function Passes.forget(session: Session)
	books[session] = nil
end

-- The client of `session` says that its player just bought `key` or started a free trial. Lends them
-- the pass, unless a loan before ended with no confirmation, and asks Roblox now.
function Passes.hinted(session: Session, key: string)
	local book = books[session]
	-- Reason: `entries` is read by whatever key the prompt had.
	local entry = if book then book.entries[key :: PassKey] else nil
	if book == nil or entry == nil then
		return
	end
	entry.wasHinted = true
	if not entry.isOwned and not entry.wasLent then
		entry.isOwned, entry.wasLent = true, true
		entry.graceUntil = ctx.deps.clock() + Config.PassGraceSeconds
		report(session, book, true)
	end
	entry.nextAt = 0
	readDue(session, book)
end

-- Whether the player of `session` has `key` now.
function Passes.isOwned(session: Session, key: PassKey): boolean
	local book = books[session]
	local entry = if book then book.entries[key] else nil
	return entry ~= nil and entry.isOwned
end

-- Whether the player of `session` already had `key` when they came: it counts for the time away.
function Passes.cameWith(session: Session, key: PassKey): boolean
	local book = books[session]
	local entry = if book then book.entries[key] else nil
	return entry ~= nil and entry.cameWith
end

-- Whether every pass of `session` was read at least once.
function Passes.isKnown(session: Session): boolean
	local book = books[session]
	return book ~= nil and book.isKnown
end

return Passes
