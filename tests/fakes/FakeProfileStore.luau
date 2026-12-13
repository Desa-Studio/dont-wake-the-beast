--!strict
-- Hand-made profile store for tests, with the shape of what `ProfileStore.New` returns
-- (vendor/ProfileStore.luau) and the part of its behavior that Persistence relies on:
--   * StartSessionAsync returns nil at once when the server is closing (`IsClosing`), and throws
--     for a key whose session is already open in this server. Otherwise it yields: here the call
--     stays pending until the test calls `answer`.
--   * It returns nil when the load failed, when the server started closing or `Cancel` returns
--     true by the time the answer arrives, and to the earlier of two calls for the same key: the
--     newer call takes the answer. A profile that did not exist is written as its session starts.
--   * Ending a session with a last save (EndSession, another server asking for it, the server
--     closing) saves the data, makes the profile inactive and fires OnLastSave with "Manual",
--     "External" or "Shutdown" and then OnSessionEnd, also when this server asked for the end.
--     A session lost without asking (`loseSession`) fires only OnSessionEnd and saves nothing.
--   * Save and EndSession do nothing on a profile that is no longer active.
-- Where the real store differs, and the tests here do not follow it:
--   * It waits for the DataStore to be ready before the "already open" check, so it may yield
--     before it throws; here it throws at once.
--   * It fires OnLastSave and OnSessionEnd when the last save starts and writes the data after;
--     here the data is written first. Nothing reads the store between the two.
--   * A failed DataStore call is retried inside one StartSessionAsync with its own backoff, until
--     `Cancel` turns true; `failNext` stands for the call that gave up.
--   * In Studio without DataStore access its BindToClose only sets IsClosing and ends no session;
--     `close` ends them all, as a live server does.
--   * Save and EndSession of the real store run their DataStore call in a new thread, and Save on
--     an inactive profile warns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type LastSaveReason = Context.LastSaveReason

-- Reason: saved data is whatever the test or the code under test put in the profile.
type Data = { [string]: any }

export type FakeProfile = {
	Data: Data,
	FirstSessionTime: number,
	UserIds: { number },
	OnLastSave: Packages.Signal<LastSaveReason>,
	OnSessionEnd: Packages.Signal<>,
	-- How many times Save wrote the data while the session was active.
	saves: number,
	IsActive: (self: FakeProfile) -> boolean,
	Reconcile: (self: FakeProfile) -> (),
	AddUserId: (self: FakeProfile, userId: number) -> (),
	EndSession: (self: FakeProfile) -> (),
	Save: (self: FakeProfile) -> (),
}

-- More rounds of answers than any load needs: past this, the code under test retries forever.
local MAX_ANSWER_ROUNDS = 20

local FakeProfileStore = {}
FakeProfileStore.__index = FakeProfileStore

type Fields = {
	-- The time the store gives a profile that it creates, as `Profile.FirstSessionTime`.
	now: number,
	-- True once `close` ran, like the real store's flag after its BindToClose.
	IsClosing: boolean,
	-- False imitates a store that read `Cancel` before it turned true: the profile comes back.
	honorsCancel: boolean,
	_template: Data,
	_saved: { [string]: Data },
	_created: { [string]: number },
	_active: { [string]: FakeProfile },
	_starts: { [string]: number },
	_pending: { thread },
	-- The newest StartSessionAsync waiting for each key: the one that takes the answer.
	_newest: { [string]: thread },
	_failures: number,
}

export type FakeProfileStore = typeof(setmetatable({} :: Fields, FakeProfileStore))

local function deepCopy(data: Data): Data
	local copy = {}
	for key, value in data do
		copy[key] = if type(value) == "table" then deepCopy(value) else value
	end
	return copy
end

-- Fills the string keys that `target` lacks from `template`, like the store's own Reconcile.
local function reconcile(target: Data, template: Data)
	for key, value in template do
		if type(key) ~= "string" then
			continue
		end
		if target[key] == nil then
			target[key] = if type(value) == "table" then deepCopy(value) else value
		elseif type(target[key]) == "table" and type(value) == "table" then
			reconcile(target[key], value)
		end
	end
end

-- Ends the session of `profile`. With a `reason`, as the store does it: the last save, OnLastSave
-- and then OnSessionEnd. Without one, the session was lost: only OnSessionEnd, nothing saved.
local function finish(
	self: FakeProfileStore,
	key: string,
	profile: FakeProfile,
	reason: LastSaveReason?
)
	self._active[key] = nil
	if reason then
		self._saved[key] = deepCopy(profile.Data)
		profile.OnLastSave:Fire(reason)
	end
	profile.OnSessionEnd:Fire()
end

-- Starts the session of `key` and returns its profile; a key without data gets the template.
local function open(store: FakeProfileStore, key: string): FakeProfile
	if not store._saved[key] then
		store._saved[key] = deepCopy(store._template)
		store._created[key] = store.now
	end
	local onLastSave: Packages.Signal<LastSaveReason> = Signal.new()
	local onSessionEnd: Packages.Signal<> = Signal.new()
	local profile: FakeProfile = {
		Data = deepCopy(store._saved[key]),
		FirstSessionTime = store._created[key] or 0,
		UserIds = {},
		OnLastSave = onLastSave,
		OnSessionEnd = onSessionEnd,
		saves = 0,
		IsActive = function(self: FakeProfile): boolean
			return store._active[key] == self
		end,
		Reconcile = function(self: FakeProfile)
			reconcile(self.Data, store._template)
		end,
		AddUserId = function(self: FakeProfile, userId: number)
			if not table.find(self.UserIds, userId) then
				table.insert(self.UserIds, userId)
			end
		end,
		EndSession = function(self: FakeProfile)
			if self:IsActive() then
				finish(store, key, self, "Manual")
			end
		end,
		Save = function(self: FakeProfile)
			if self:IsActive() then
				store._saved[key] = deepCopy(self.Data)
				self.saves += 1
			end
		end,
	}
	store._active[key] = profile
	return profile
end

-- Creates an empty store whose new profiles start as a copy of `template`.
-- Reason: the template has the caller's own profile type; the store copies it as plain data.
function FakeProfileStore.new(template: any?): FakeProfileStore
	return setmetatable({
		now = 0,
		IsClosing = false,
		honorsCancel = true,
		_template = deepCopy(template or {}),
		_saved = {},
		_created = {},
		_active = {},
		_starts = {},
		_pending = {},
		_newest = {},
		_failures = 0,
	}, FakeProfileStore)
end

-- The store's own call. Yields until the test calls `answer`, unless the server is closing.
function FakeProfileStore.StartSessionAsync(
	self: FakeProfileStore,
	key: string,
	params: Context.StartSessionParams?
): FakeProfile?
	self._starts[key] = (self._starts[key] or 0) + 1
	if self.IsClosing then
		return nil
	end
	if self._active[key] then
		error(`FakeProfileStore: the profile "{key}" is already loaded in this session`)
	end
	local thread = coroutine.running()
	self._newest[key] = thread
	table.insert(self._pending, thread)
	coroutine.yield()
	if self._newest[key] ~= thread then
		-- A newer call for the same key took this answer.
		return nil
	end
	self._newest[key] = nil
	if self.IsClosing then
		return nil
	end
	if self._failures > 0 then
		self._failures -= 1
		return nil
	end
	local cancel = params and params.Cancel
	if self.honorsCancel and cancel and cancel() then
		return nil
	end
	-- An earlier call for the same key got the session while this one waited.
	if self._active[key] then
		return nil
	end
	return open(self, key)
end

-- Answers every pending StartSessionAsync, and the calls those answers lead to, until none is left.
function FakeProfileStore.answer(self: FakeProfileStore)
	for _ = 1, MAX_ANSWER_ROUNDS do
		if #self._pending == 0 then
			return
		end
		local waiting = self._pending
		self._pending = {}
		for _, thread in waiting do
			task.spawn(thread)
		end
	end
	error("FakeProfileStore: calls keep arriving; the code under test retries without end")
end

-- Makes the next `count` answers fail the way a load that never got through does: with nil.
function FakeProfileStore.failNext(self: FakeProfileStore, count: number)
	self._failures = count
end

-- Another server asks for the session of `key`: the profile here saves for the last time with
-- the reason "External" and ends.
function FakeProfileStore.stealSession(self: FakeProfileStore, key: string)
	local profile = self._active[key]
	assert(profile, `FakeProfileStore: no active session for "{key}"`)
	finish(self, key, profile, "External")
end

-- Another server took the session of `key` without asking, and the store finds out at a save:
-- the profile here ends without a last save, and OnLastSave does not fire.
function FakeProfileStore.loseSession(self: FakeProfileStore, key: string)
	local profile = self._active[key]
	assert(profile, `FakeProfileStore: no active session for "{key}"`)
	finish(self, key, profile, nil)
end

-- The server is closing, as the store sees it through its own BindToClose: every active session
-- ends with its last save, with the reason "Shutdown", and no session starts from here on.
function FakeProfileStore.close(self: FakeProfileStore)
	self.IsClosing = true
	for key, profile in table.clone(self._active) do
		finish(self, key, profile, "Shutdown")
	end
end

-- Puts `data` under `key` as if an earlier session had saved it at `createdAt`.
function FakeProfileStore.seed(self: FakeProfileStore, key: string, data: Data, createdAt: number?)
	self._saved[key] = deepCopy(data)
	self._created[key] = createdAt or 0
end

-- Returns a copy of what is saved under `key`, or nil when nothing was ever written there.
function FakeProfileStore.saved(self: FakeProfileStore, key: string): Data?
	local data = self._saved[key]
	return if data then deepCopy(data) else nil
end

-- Returns the profile whose session is open under `key`, or nil.
function FakeProfileStore.active(self: FakeProfileStore, key: string): FakeProfile?
	return self._active[key]
end

-- Returns how many times StartSessionAsync was called for `key`, the calls that threw included.
function FakeProfileStore.starts(self: FakeProfileStore, key: string): number
	return self._starts[key] or 0
end

-- Returns this fake typed as the store that `ctx.deps.profileStore` holds.
function FakeProfileStore.asStore(self: FakeProfileStore): Context.ProfileStore
	-- Reason: the fake stands in for third-party code whose `self` is its own class.
	return (self :: any) :: Context.ProfileStore
end

return FakeProfileStore
