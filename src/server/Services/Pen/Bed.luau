--!strict
-- Bed: the Dream Bed of each pen (spec 010, P). The hour its beast wakes up at is saved in Unix time in the very
-- entry of the beast, so it goes wherever the beast goes; while the player is here, it is kept on the clock the
-- clients share. Only the server decides that a dream is over. Pen writes the pen; this says what.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local DreamRules = require(ReplicatedStorage.Shared.Rules.DreamRules)
local EconomyRules = require(ReplicatedStorage.Shared.Rules.EconomyRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Ledger = require(script.Parent.Ledger)

type ServerContext = Context.ServerContext
type Session = Context.Session
type PenEntry = Economy.PenEntry

-- When the beast in the bed wakes up, on the clock of the clients, and how long its whole dream is.
type Dream = { read wakesAt: number, read seconds: number }

-- What Bed asks of Pen: the profile of a ready session with its pen open, and to put `entry` where the one at
-- `index` is, calling `mark` once nothing can fail.
export type Hooks = {
	read profileOf: (session: Session) -> Profile.Profile?,
	read replace: (
		session: Session,
		profile: Profile.Profile,
		index: number,
		entry: PenEntry,
		mark: () -> ()
	) -> (),
}

local SCOPE = "Pen"

local bedChanged: Packages.Signal<Session> = Signal.new()
local used: Packages.Signal<Session, Economy.BedUse, number> = Signal.new()

local Bed = {}

-- Fires when a beast goes into the bed or out of it, and when a pen loads with one in it.
Bed.Changed = bedChanged
-- Fires with what a player does with the bed and which of their dreams it is, from 1.
Bed.Used = used

local ctx: ServerContext
local hooks: Hooks
local wallTime: () -> number
-- The dream of the bed of each open session, for those with a beast in it. No other module writes it.
local dreams: { [Session]: Dream } = {}

-- The pen of `profile` as the rules read it.
local function entriesIn(profile: Profile.Profile): { PenEntry }
	-- Reason: saved data; ProfileRules.validate checks each mutation on load.
	return profile.beasts :: any
end

-- Stores the context and what Bed asks of Pen. Must not yield.
function Bed.init(context: ServerContext, penHooks: Hooks)
	ctx = context
	hooks = penHooks
	wallTime = assert(context.deps.wallTime, "Pen needs deps.wallTime")
end

-- Tells the client of `session` which beast woke up, as it is now.
local function tellWoke(session: Session, profile: Profile.Profile, entry: PenEntry)
	local woke: Economy.Woke = {
		species = entry.species,
		mutation = entry.mutation,
		size = entry.size,
		number = profile.dreamsDone,
	}
	ctx.PlayerStateSync.set(session, "woke", woke)
end

-- Reads the bed of `profile`, the one of `session` that just loaded: a beast whose hour came while the player was
-- away is up and bigger already, in the profile itself, before anybody reads the pen. Nobody waits longer than a
-- dream lasts, whatever hour was saved, and there is one bed. Returns whether one woke up.
function Bed.open(session: Session, profile: Profile.Profile): boolean
	local entries = entriesIn(profile)
	local index = DreamRules.sleeper(entries)
	if index == nil then
		return false
	end
	for other = index + 1, #entries do
		entries[other] = DreamRules.awake(entries[other])
	end
	local entry, seconds = entries[index], DreamRules.seconds(profile.dreamsDone)
	-- Reason: `sleeper` finds an entry with its hour.
	local left = math.min(DreamRules.left(entry.wakesAt :: number, wallTime()), seconds)
	if left > 0 then
		entries[index] = DreamRules.asleep(entry, wallTime() + left)
		dreams[session] = { wakesAt = Ledger.now() + left, seconds = seconds }
		bedChanged:Fire(session)
		used:Fire(session, "Early", profile.dreamsDone + 1)
		return false
	end
	entries[index] = DreamRules.grown(entry)
	profile.dreamsDone += 1
	tellWoke(session, profile, entries[index])
	used:Fire(session, "Returned", profile.dreamsDone)
	return true
end

-- The beast in the bed of `session`, or nil when it is empty.
function Bed.of(session: Session): Economy.Bed?
	local profile = hooks.profileOf(session)
	local dream = dreams[session]
	if profile == nil or dream == nil then
		return nil
	end
	local entries = entriesIn(profile)
	-- A sale of another beast moves it.
	local index = assert(DreamRules.sleeper(entries), "Bed: the sleeper left the pen")
	return {
		index = index,
		entry = DreamRules.awake(entries[index]),
		wakesAt = dream.wakesAt,
		seconds = dream.seconds,
	}
end

-- Asks for a save: what a dream changes is not lost with the server.
local function save(session: Session)
	if not ctx.Persistence.saveSoon(session) then
		Log.count(SCOPE, "save_failed")
	end
end

-- Whether the team closed the beds (Switches): they take nobody else, and who sleeps in one finishes its dream.
local function isClosed(): boolean
	local switches: Context.SwitchesService? = ctx.Switches
	return switches ~= nil and not switches.values().bed
end

-- Puts the beast at `index` of the pen of `session` in the bed when it is `expected`. Refuses one that is not
-- there, one that would not grow, any while another one sleeps and all of them while the beds are closed.
function Bed.tuck(session: Session, index: number, expected: PenEntry): Result.Result<boolean>
	local profile = hooks.profileOf(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local entry = entriesIn(profile)[index]
	if entry == nil or not EconomyRules.sameEntry(entry, expected) then
		return Result.fail("no_such_beast")
	elseif dreams[session] then
		return Result.fail("bed_taken")
	elseif isClosed() then
		return Result.fail("bed_closed")
	elseif not DreamRules.canGrow(entry) then
		return Result.fail("no_growth")
	end
	local seconds = DreamRules.seconds(profile.dreamsDone)
	local asleep = DreamRules.asleep(entry, wallTime() + seconds)
	hooks.replace(session, profile, index, asleep, function()
		dreams[session] = { wakesAt = Ledger.now() + seconds, seconds = seconds }
	end)
	bedChanged:Fire(session)
	used:Fire(session, "Tucked", profile.dreamsDone + 1)
	save(session)
	return Result.ok(true)
end

-- Takes the beast at `index` of the pen of `session` out of the bed before its time, as it went in: that dream
-- does not count.
function Bed.rouse(session: Session, index: number, expected: PenEntry): Result.Result<boolean>
	local profile = hooks.profileOf(session)
	if profile == nil then
		return Result.fail("not_ready")
	end
	local entry = entriesIn(profile)[index]
	if entry == nil or not EconomyRules.sameEntry(entry, expected) then
		return Result.fail("no_such_beast")
	elseif entry.wakesAt == nil then
		return Result.fail("not_asleep")
	end
	hooks.replace(session, profile, index, DreamRules.awake(entry), function()
		dreams[session] = nil
	end)
	bedChanged:Fire(session)
	used:Fire(session, "Roused", profile.dreamsDone + 1)
	save(session)
	return Result.ok(true)
end

-- Wakes the beast in the bed of `session`, whose profile is `profile`, up once its hour comes.
function Bed.check(session: Session, profile: Profile.Profile)
	local dream = dreams[session]
	if dream == nil or DreamRules.left(dream.wakesAt, Ledger.now()) > 0 then
		return
	end
	local entries = entriesIn(profile)
	local index = assert(DreamRules.sleeper(entries), "Bed: the sleeper left the pen")
	local entry = DreamRules.grown(entries[index])
	hooks.replace(session, profile, index, entry, function()
		dreams[session] = nil
		profile.dreamsDone += 1
	end)
	tellWoke(session, profile, entry)
	bedChanged:Fire(session)
	used:Fire(session, "Woke", profile.dreamsDone)
	save(session)
end

-- The player of `session` leaves: their beast sleeps on in the profile.
function Bed.forget(session: Session)
	dreams[session] = nil
end

return Bed
