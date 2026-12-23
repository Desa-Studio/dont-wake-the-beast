--!strict
-- Passes: which passes each player has now (decision D87). They are read from Roblox, never saved:
-- when the player joins, every PassCheckSeconds and when a prompt closes as bought. That close is the
-- word of the client, so it gives nothing: the pass is pending, and it is read every
-- PassConfirmSeconds until Roblox says yes or PassPendingSeconds pass. A read that fails, or that says
-- nothing in PassReadSeconds, keeps what was known and is tried again soon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ShopTypes = require(ReplicatedStorage.Shared.Types.Shop)

type Session = Context.Session
type PassKey = ShopTypes.PassKey

-- What is known of one pass of one player. `pendingUntil` is set while Roblox has to confirm its
-- purchase. `cameWith`: the first read said yes, with no purchase before it. The reads are numbered:
-- `asked` is the last one, `answered` the last one that said something and `readUntil`, while one is
-- on its way, when it is given up.
type Entry = {
	isOwned: boolean,
	isRead: boolean,
	wasHinted: boolean,
	cameWith: boolean,
	isFailing: boolean,
	asked: number,
	answered: number,
	readUntil: number?,
	nextAt: number,
	pendingUntil: number?,
}

-- The passes for sale of one session, and whether each was read at least once. The pending ones share
-- one read every PassConfirmSeconds, the next at `confirmAt`, and the closes of a prompt the shop did
-- not open, one every PassStraySeconds, the next at `strayAt`.
type Book = {
	entries: { [PassKey]: Entry },
	isKnown: boolean,
	confirmAt: number,
	strayAt: number,
}

-- What the shop does when the passes of a session changed or all of them are known, and when only
-- which ones are pending or not read yet did.
export type Hooks = {
	read changed: (session: Session) -> (),
	read waitingChanged: (session: Session) -> (),
}

local SCOPE = "Shop"

local Passes = {}

local ctx: Context.ServerContext
local hooks: Hooks
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- By session. No other module writes it.
local books: { [Session]: Book } = {}

-- Stores the context and what the shop does with a change. Must not yield.
function Passes.init(context: Context.ServerContext, shopHooks: Hooks)
	ctx = context
	hooks = shopHooks
end

-- Tells of a change in `book`: `hasChanged`, that its last pass was just read or, with `isFirst`,
-- that one more was.
local function report(session: Session, book: Book, hasChanged: boolean, isFirst: boolean)
	local isKnown = true
	for _, entry in book.entries do
		isKnown = isKnown and entry.isRead
	end
	local isNews = hasChanged or (isKnown and not book.isKnown)
	book.isKnown = isKnown
	if isNews then
		hooks.changed(session)
	elseif isFirst then
		hooks.waitingChanged(session)
	end
end

-- Takes the answer of a read: the only thing that gives a pass or takes it away.
local function take(entry: Entry, isOwned: boolean)
	if not entry.isRead then
		entry.cameWith = isOwned and not entry.wasHinted
	end
	entry.isRead = true
	entry.isOwned = isOwned
	if isOwned then
		entry.pendingUntil = nil
	end
end

-- Leaves the next read of `entry` for `seconds` from now, unless one was asked for sooner.
local function wait(entry: Entry, seconds: number)
	entry.nextAt = math.min(entry.nextAt, ctx.deps.clock() + seconds)
end

-- Ends the read of `key` on its way, which failed because of `why`: it is tried again soon.
local function fail(session: Session, key: PassKey, entry: Entry, why: string)
	entry.readUntil = nil
	wait(entry, Config.PassRetrySeconds)
	Log.count(SCOPE, "pass_read_failed")
	-- A run of failures is one problem, told once.
	if not entry.isFailing then
		Log.warn(SCOPE, `cannot read {key} of {session.userId}: {why}`)
	end
	entry.isFailing = true
end

-- Reads `key` once from Roblox. Yields, maybe for ever.
local function read(session: Session, book: Book, key: PassKey, entry: Entry)
	local marketplace = assert(ctx.deps.marketplace, "Passes: a pass for sale without marketplace")
	entry.asked += 1
	local turn = entry.asked
	entry.readUntil = ctx.deps.clock() + Config.PassReadSeconds
	-- A hint that comes during the read asks for another one, by setting an earlier time.
	entry.nextAt = math.huge
	local ok, answer = pcall(marketplace.ownsPass, session.player, key)
	-- The player may have left meanwhile.
	if books[session] ~= book then
		return
	end
	local isLate = turn ~= entry.asked or entry.readUntil == nil
	-- Given up: a yes still counts, unless a newer read said something since.
	if isLate and not (ok and answer == true and turn > entry.answered) then
		return
	elseif not ok then
		fail(session, key, entry, tostring(answer))
		return
	end
	local wasOwned, wasRead = entry.isOwned, entry.isRead
	entry.answered = turn
	take(entry, answer == true)
	entry.isFailing = false
	-- The next read of a late one is on its way or has its time already.
	if not isLate then
		entry.readUntil = nil
		wait(
			entry,
			if entry.pendingUntil then Config.PassConfirmSeconds else Config.PassCheckSeconds
		)
	end
	report(session, book, entry.isOwned ~= wasOwned, not wasRead)
end

-- Gives up the reads of `book` that said nothing in time.
local function giveUp(session: Session, book: Book, now: number)
	for key, entry in book.entries do
		if entry.readUntil and now >= entry.readUntil then
			fail(session, key, entry, `no answer in {Config.PassReadSeconds} s`)
		end
	end
end

-- Stops waiting for the purchases that Roblox did not confirm in time; the usual reads go on.
local function expire(session: Session, book: Book, now: number)
	for _, entry in book.entries do
		if entry.pendingUntil and now >= entry.pendingUntil then
			entry.pendingUntil = nil
			hooks.waitingChanged(session)
		end
	end
end

-- Reads every pass of `book` that is due, each in its own thread; of the pending ones only the one
-- that waits longest, and only when it is their turn.
local function readDue(session: Session, book: Book)
	local now = ctx.deps.clock()
	local pendingKey: PassKey?, pending: Entry? = nil, nil
	for key, entry in book.entries do
		if entry.readUntil or now < entry.nextAt then
			continue
		elseif entry.pendingUntil == nil then
			task.spawn(read, session, book, key, entry)
		elseif pending == nil or entry.nextAt < pending.nextAt then
			pendingKey, pending = key, entry
		end
	end
	if pendingKey and pending and now >= book.confirmAt then
		book.confirmAt = now + Config.PassConfirmSeconds
		task.spawn(read, session, book, pendingKey, pending)
	end
end

-- Starts the loop that reads the passes again.
function Passes.start()
	connections:Connect(ctx.deps.frame, function()
		debug.profilebegin("Passes")
		for session, book in books do
			if session.state ~= "closing" then
				local now = ctx.deps.clock()
				giveUp(session, book, now)
				expire(session, book, now)
				readDue(session, book)
			end
		end
		debug.profileend()
	end)
end

-- Reads the passes of a session that opened, before its profile loads. A pass that is not for sale
-- counts as read and not owned.
function Passes.track(session: Session)
	local book: Book = { entries = {}, isKnown = false, confirmAt = 0, strayAt = 0 }
	for _, key in ShopTypes.PassKeys do
		if ctx.Shop.isForSale(key) then
			book.entries[key] = {
				isOwned = false,
				isRead = false,
				wasHinted = false,
				cameWith = false,
				isFailing = false,
				asked = 0,
				answered = 0,
				readUntil = nil,
				nextAt = 0,
				pendingUntil = nil,
			}
		end
	end
	books[session] = book
	readDue(session, book)
	report(session, book, false, false)
end

-- Forgets the passes of a session that is closing.
function Passes.forget(session: Session)
	books[session] = nil
end

-- The client of `session` says that its player just bought `key` or started a free trial. With
-- `isPrompted`, in the prompt the shop opened: the pass is pending until Roblox confirms it. If not, it
-- may be Roblox's own Shop button: it is worth one read, now and then.
function Passes.hinted(session: Session, key: string, isPrompted: boolean)
	local book = books[session]
	-- Reason: `entries` is read by whatever key the prompt had.
	local entry = if book then book.entries[key :: PassKey] else nil
	if book == nil or entry == nil or entry.isOwned then
		return
	end
	-- Also when it gets no read of its own: a pass bought now does not count for the time away.
	entry.wasHinted = true
	local now = ctx.deps.clock()
	if isPrompted then
		entry.pendingUntil = now + Config.PassPendingSeconds
		hooks.waitingChanged(session)
	elseif now < book.strayAt then
		return
	else
		book.strayAt = now + Config.PassStraySeconds
	end
	entry.nextAt = 0
	readDue(session, book)
end

-- Whether the player of `session` may have paid for `key`, which Roblox has not confirmed yet.
function Passes.isPending(session: Session, key: PassKey): boolean
	local book = books[session]
	local entry = if book then book.entries[key] else nil
	return entry ~= nil and entry.pendingUntil ~= nil
end

-- Whether `key` is for sale and Roblox has not said yet if the player of `session` owns it.
function Passes.isUnread(session: Session, key: PassKey): boolean
	local book = books[session]
	local entry = if book then book.entries[key] else nil
	return entry ~= nil and not entry.isRead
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
