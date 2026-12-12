--!strict
-- Persistence: owns the saved profile of each session. It loads the profile when the player
-- enters, holds its session in the store while the player is here and gives it back on the way out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trove = require(ReplicatedStorage.Packages.Trove)
local Config = require(ReplicatedStorage.Shared.Config.Persistence)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Profile = require(ReplicatedStorage.Shared.Types.Profile)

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

-- Ends the profile session of `session` if this server still holds it: the store saves for the
-- last time and frees the profile for the next server. Does not wait for that save.
local function release(session: Session)
	local stored = profiles[session]
	if stored then
		profiles[session] = nil
		stored:EndSession()
	end
end

-- Sends the player out with `message`, unless the player is already leaving.
local function kick(session: Session, message: string)
	if session.state ~= "closing" then
		session.player:Kick(message)
	end
end

-- One attempt to start the profile session of `key`. Returns nil when the store could not start
-- it, when the attempt ran out of time or when the player left meanwhile. Yields.
local function startSession(session: Session, key: string): StoredProfile?
	local deadline = ctx.deps.clock() + Config.LoadAttemptSeconds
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
-- of a version this server cannot read; the saved data is then as the store handed it over.
local function prepare(session: Session, stored: StoredProfile): Profile.Profile?
	local profile: Profile.Profile? = nil
	local ok, failure = pcall(function()
		profile = ProfileRules.migrate(stored.Data)
	end)
	if not ok or not profile then
		Log.count(SCOPE, "profile_unreadable")
		Log.warn(SCOPE, `cannot read the profile of user {session.userId}: {tostring(failure)}`)
		return nil
	end
	-- After `migrate`, which refuses a profile before anything has written to it.
	stored:Reconcile()
	stored:AddUserId(session.userId)
	ProfileRules.markCreated(profile, stored.FirstSessionTime)
	return profile
end

-- Hands the loaded profile to the session and ties the profile session to the player's stay.
local function adopt(session: Session, stored: StoredProfile, profile: Profile.Profile)
	profiles[session] = stored
	if not ctx.PlayerSession.markReady(session, profile) then
		-- The player left while the store was answering: nobody will play with this profile.
		release(session)
		return
	end
	local connection = stored.OnSessionEnd:Connect(function()
		-- The store ended the session without this module asking: another server took the
		-- profile, or the server is closing. From here on nothing the player does would be saved.
		profiles[session] = nil
		Log.count(SCOPE, "session_ended")
		kick(session, Config.SessionEndedMessage)
	end)
	-- Runs after every listener of SessionClosing, so what they write on the way out is saved.
	-- It stops listening first: the end it asks for itself is not news.
	session.trove:Add(function()
		connection:Disconnect()
		release(session)
	end)
end

-- Loads the profile of `session`, in up to Config.LoadAttempts attempts, and makes the session
-- ready; a player whose profile cannot be loaded does not get in. It runs in its own thread, which
-- no trove cancels: the store has to finish every call it started, or it would keep open a
-- profile session that nobody holds.
local function load(session: Session)
	local key = string.format(Config.KeyFormat, session.userId)
	for _ = 1, Config.LoadAttempts do
		local stored = startSession(session, key)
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
		if session.state ~= "loading" then
			return
		end
		Log.count(SCOPE, "load_attempt_failed")
	end
	Log.count(SCOPE, "load_failed")
	Log.warn(SCOPE, `gave up loading the profile of user {session.userId}`)
	kick(session, Config.LoadFailedMessage)
end

-- Stores dependencies. Must not yield.
function Persistence.init(context: ServerContext)
	ctx = context
	store = assert(context.deps.profileStore, "Persistence: deps.profileStore is missing")
end

-- Starts loading the profile of every session, the ones already open included. The store closes
-- every profile session by itself when the server closes (vendor/ProfileStore.luau binds to the
-- close of the server), so this module binds nothing: it hears each end through OnSessionEnd.
function Persistence.start()
	connections:Add(ctx.PlayerSession.observe(function(session: Session)
		-- In its own thread: the load waits for the store.
		task.spawn(load, session)
	end))
end

-- Starts a save of the session's profile now, without waiting for it. Returns false, and saves
-- nothing, when the session has no profile loaded or its profile session has ended.
function Persistence.saveNow(session: Session): boolean
	local stored = profiles[session]
	if not stored or not stored:IsActive() then
		return false
	end
	stored:Save()
	return true
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.PersistenceService = Persistence

return service
