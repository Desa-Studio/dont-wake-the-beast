--!strict
-- Persistence: owns the saved profile of each session. It loads the profile when the player
-- enters, holds its session in the store while the player is here and gives it back on the way out.
-- In between it saves on demand: at once (saveNow) or grouped, one save per gap (saveSoon, D75).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)
local Confirm = require(script.Confirm)
local Mail = require(script.Mail)
local SaveGap = require(script.SaveGap)

type ServerContext = Context.ServerContext
type Session = Context.Session
type StoredProfile = Context.StoredProfile

local SCOPE = "Persistence"

local Persistence = {}

Persistence.name = "Persistence"

local ctx: ServerContext
local store: Context.ProfileStore
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
-- The profile session this server holds for each ready session. An entry leaves when that
-- profile session ends, whoever ended it. No other module writes it.
local profiles: { [Session]: StoredProfile } = {}

-- Lets go of the profile session of `session` and of the saves it was waiting for.
local function forget(session: Session)
	profiles[session] = nil
	SaveGap.forget(session)
end

-- Ends the profile session of `session` if this server still holds it: the store saves for the
-- last time and frees the profile for the next server. Does not wait for that save.
local function release(session: Session)
	local stored = profiles[session]
	if stored then
		forget(session)
		stored:EndSession()
	end
end

-- Sends the player out with `message`, unless the player is already leaving.
local function kick(session: Session, message: string)
	if session.state ~= "closing" then
		session.player:Kick(message)
	end
end

-- Whether a load still has a reason to go on: the player is waiting for it and the store will
-- still start sessions. A closing store answers nil to every start.
local function loadWanted(session: Session): boolean
	return session.state == "loading" and not store.IsClosing
end

-- Ends a load that has no reason to go on: returns false, and does nothing, while it has one.
-- A player still waiting while the server closes goes out with the closing message.
local function dropUnwanted(session: Session): boolean
	if loadWanted(session) then
		return false
	end
	if session.state == "loading" then
		kick(session, Config.ServerClosingMessage)
	end
	return true
end

-- One attempt to start the profile session of `key`, which has until `deadline`. Returns nil when
-- the store could not start it, when the attempt ran out of time or when the player left
-- meanwhile. Yields.
local function startSession(session: Session, key: string, deadline: number): StoredProfile?
	-- The store keeps trying for as long as this returns false, and gives the profile back by
	-- itself when it turns true after the session was already taken.
	local function cancel(): boolean
		return session.state ~= "loading" or ctx.deps.clock() >= deadline
	end
	local stored: StoredProfile? = nil
	local ok, failure = pcall(function()
		stored = store:StartSessionAsync(key, { Cancel = cancel })
	end)
	if not ok then
		Log.warn(SCOPE, `the store refused to start the session of {key}: {tostring(failure)}`)
	end
	return stored
end

-- Turns what the store loaded into the profile the session plays with. Returns nil when it is
-- of a version this server cannot read or does not pass ProfileRules.validate; the saved data is
-- then as the store handed it over. Counts each thing that came broken and was mended (D97).
local function prepare(session: Session, stored: StoredProfile): Profile.Profile?
	local profile: Profile.Profile? = nil
	local mended: { string } = {}
	local ok, failure = pcall(function()
		profile, mended = ProfileRules.migrate(stored.Data)
	end)
	if not ok or not profile then
		Log.count(SCOPE, "profile_unreadable")
		Log.warn(SCOPE, `cannot read the profile of user {session.userId}: {tostring(failure)}`)
		return nil
	end
	for _ in mended do
		Log.count(SCOPE, "profile_mended")
	end
	if #mended > 0 then
		Log.warn(SCOPE, `mended {table.concat(mended, ", ")} of user {session.userId}`)
	end
	-- After `migrate`, which refuses a profile before anything has written to it.
	stored:Reconcile()
	stored:AddUserId(session.userId)
	ProfileRules.markCreated(profile, stored.FirstSessionTime)
	return profile
end

-- Listens for the store ending the profile session of `session` without this module asking, and
-- sends the player out with the message of its cause. Returns a function that stops listening.
local function watchEnd(session: Session, stored: StoredProfile): () -> ()
	-- The real store does not always say why (it may find out at a save that another server took
	-- the profile), so anything but "Shutdown" reads as the profile having moved.
	local lastSave: Context.LastSaveReason? = nil
	local onLastSave = stored.OnLastSave:Connect(function(reason: Context.LastSaveReason)
		lastSave = reason
	end)
	local onSessionEnd = stored.OnSessionEnd:Connect(function()
		-- From here on nothing the player does would be saved.
		forget(session)
		Log.count(SCOPE, "session_ended")
		local closing = lastSave == "Shutdown"
		kick(session, if closing then Config.ServerClosingMessage else Config.SessionMovedMessage)
		-- After the kick, which skips a closing session: the player may stay a moment longer, and
		-- the services stop writing for a session that is no longer ready (decision D68).
		ctx.PlayerSession.markEnded(session)
	end)
	return function()
		onLastSave:Disconnect()
		onSessionEnd:Disconnect()
	end
end

-- Hands the loaded profile to the session and ties the profile session to the player's stay.
local function adopt(session: Session, stored: StoredProfile, profile: Profile.Profile)
	if session.state ~= "loading" then
		-- The player left while the store was answering: nobody will play with this profile.
		stored:EndSession()
		return
	end
	profiles[session] = stored
	local unwatch = watchEnd(session, stored)
	-- Registered before markReady: a listener of SessionReady may already send the player out.
	-- Runs after every listener of SessionClosing, so what they write on the way out is saved.
	-- It stops listening first: the end it asks for itself is not news.
	local function cleanUp()
		unwatch()
		release(session)
	end
	session.trove:Add(cleanUp)
	if ctx.PlayerSession.markReady(session, profile) then
		Mail.follow(session, stored)
	else
		cleanUp()
	end
end

-- Waits Config.LoadRetrySeconds before the next attempt, frame by frame on the server clock, so a
-- test moves it with its fake clock. Stops early once the load is no longer wanted.
local function waitToRetry(session: Session)
	local retryAt = ctx.deps.clock() + Config.LoadRetrySeconds
	while loadWanted(session) and ctx.deps.clock() < retryAt do
		task.wait()
	end
end

-- Loads the profile of `session`, in up to Config.LoadAttempts attempts, and makes the session
-- ready; a player whose profile cannot be loaded does not get in. It runs in its own thread, which
-- no trove cancels: the store has to finish every call it started, or it would keep open a
-- profile session that nobody holds.
local function load(session: Session)
	local key = string.format(Config.KeyFormat, session.userId)
	for attempt = 1, Config.LoadAttempts do
		local deadline = ctx.deps.clock() + Config.LoadAttemptSeconds
		local stored = startSession(session, key, deadline)
		if stored then
			local profile = prepare(session, stored)
			if profile then
				adopt(session, stored, profile)
			else
				-- Asking again would read the same data: give the profile back as it came.
				stored:EndSession()
				kick(session, Config.LoadFailedMessage)
			end
			return
		end
		if dropUnwanted(session) then
			return
		end
		Log.count(SCOPE, "load_attempt_failed")
		-- An attempt that used up its time already waited; one that failed at once waits here.
		if attempt < Config.LoadAttempts and ctx.deps.clock() < deadline then
			waitToRetry(session)
			if dropUnwanted(session) then
				return
			end
		end
	end
	Log.count(SCOPE, "load_failed")
	Log.warn(SCOPE, `gave up loading the profile of user {session.userId}`)
	kick(session, Config.LoadFailedMessage)
end

-- Notes that the store could not reach `key` of the DataStore `storeName`. When it is the profile of a
-- ready session, what failed was a save, which the store only tries again at its autosave: it is made
-- again sooner. A load that failed has its own attempts, and the store repeats the last save by itself.
local function onStoreError(storeName: string, key: string)
	if storeName ~= Config.StoreName then
		return
	end
	for session in profiles do
		if string.format(Config.KeyFormat, session.userId) == key then
			SaveGap.failed(session, ctx.deps.clock())
			return
		end
	end
end

-- Counts and warns what the store reports about itself, so that it shows in the server's log.
local function listenToStore(events: Context.ProfileStoreEvents)
	connections:Add(events.OnError:Connect(function(message: string, storeName: string, key: string)
		Log.count(SCOPE, "store_error")
		Log.warn(SCOPE, `the store failed on {key}: {message}`)
		onStoreError(storeName, key)
	end))
	connections:Add(events.OnOverwrite:Connect(function(_: string, key: string)
		Log.count(SCOPE, "store_overwrite")
		Log.warn(SCOPE, `the store could not read {key} and overwrote it with a new profile`)
	end))
	connections:Add(events.OnCriticalToggle:Connect(function(isCritical: boolean)
		if isCritical then
			Log.warn(SCOPE, "store is in critical state")
		end
	end))
end

-- Stores dependencies. Must not yield.
function Persistence.init(context: ServerContext)
	ctx = context
	store = assert(context.deps.profileStore, "Persistence: deps.profileStore is missing")
end

-- Starts loading the profile of every session, the ones already open included. This module binds
-- nothing to the close of the server: the store does (vendor/ProfileStore.luau). On a live server
-- its BindToClose ends every profile session with a last save, and this module hears each end
-- through OnLastSave and OnSessionEnd. In Studio without DataStore access it only sets IsClosing:
-- sessions stay open and nothing is saved. Each frame it makes the pending saves whose gap ended.
function Persistence.start()
	local events = ctx.deps.profileStoreEvents
	if events then
		listenToStore(events)
	end
	connections:Add(ctx.PlayerSession.observe(function(session: Session)
		-- In its own thread: the load waits for the store.
		task.spawn(load, session)
	end))
	-- Also here, and not only when the trove releases the profile: no entry outlives its session,
	-- whatever becomes of the trove.
	connections:Connect(ctx.PlayerSession.SessionClosing, SaveGap.forget)
	connections:Connect(ctx.deps.frame, function()
		SaveGap.flush(ctx.deps.clock(), Persistence.saveNow)
	end)
end

-- Starts a save of the session's profile now, without waiting for it; it counts as the session's
-- last save and takes along the one left pending. Returns false, and saves nothing, when the
-- session has no profile loaded or its profile session has ended. True does not say that it was
-- written: the store saves in a thread of its own and tells a failure later (`onStoreError`).
function Persistence.saveNow(session: Session): boolean
	local stored = profiles[session]
	if not stored or not stored:IsActive() then
		return false
	end
	-- Before the save, which may fail before Save returns.
	SaveGap.started(session, ctx.deps.clock())
	stored:Save()
	return true
end

-- Saves the profile of `session` now if its last save was SaveGapSeconds ago or more, and otherwise
-- leaves one save pending, which the loop makes when the gap ends (decision D75). Returns false,
-- and leaves nothing pending, when the session is not ready or has no profile to save.
function Persistence.saveSoon(session: Session): boolean
	local stored = profiles[session]
	if session.state ~= "ready" or not stored or not stored:IsActive() then
		return false
	end
	if SaveGap.open(session, ctx.deps.clock()) then
		return Persistence.saveNow(session)
	end
	SaveGap.defer(session)
	return true
end

-- Saves the profile of `session` and answers whether the store kept data that `isSaved` accepts
-- (decision D86). Yields, except for a session without an open profile: false at once.
-- Reason: `saved` is what the store holds, of any shape.
function Persistence.saveConfirmed(session: Session, isSaved: (saved: any) -> boolean): boolean
	local stored = profiles[session]
	if not stored or not stored:IsActive() then
		return false
	end
	SaveGap.confirm(session)
	local isConfirmed = Confirm.save(stored, isSaved, function()
		return Persistence.saveNow(session)
	end, ctx.deps.clock)
	SaveGap.confirmed(session)
	return isConfirmed
end

-- Leaves a message of `kind` on the profile of the player with `userId`, wherever they are. Does not wait.
function Persistence.sendMail(userId: number, kind: string)
	Mail.send(store, userId, kind)
end

-- Has `reader` take the messages of `kind` of every ready session (Mail.read).
function Persistence.readMail(kind: string, reader: (session: Session) -> boolean)
	Mail.read(kind, reader)
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PersistenceService = Persistence

return service
