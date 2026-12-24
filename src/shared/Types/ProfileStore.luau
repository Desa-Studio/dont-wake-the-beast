--!strict
-- ProfileStore: what Persistence uses of the store of saved profiles. The game passes what
-- `ProfileStore.New` returns (vendor/ProfileStore.luau), which this layer cannot require; tests
-- pass FakeProfileStore. Context re-exports every type here under the same name.

export type ProfileConnection = {
	read Disconnect: (self: ProfileConnection) -> (),
}

export type ProfileSignal = {
	read Connect: (self: ProfileSignal, listener: () -> ()) -> ProfileConnection,
}

-- Why the store saved a profile for the last time: this server asked ("Manual"), another server
-- started a session for it ("External") or this server is closing ("Shutdown").
export type LastSaveReason = "Manual" | "External" | "Shutdown"

-- The signal vendor/ProfileStore.luau declares as `Profile.OnLastSave`.
export type ProfileReasonSignal = {
	read Connect: (
		self: ProfileReasonSignal,
		listener: (reason: LastSaveReason) -> ()
	) -> ProfileConnection,
}

-- The signal vendor/ProfileStore.luau declares as `Profile.OnAfterSave`.
export type ProfileSavedSignal = {
	read Connect: (
		self: ProfileSavedSignal,
		-- Reason: the same data as `StoredProfile.LastSavedData`, of any shape.
		listener: (lastSavedData: any) -> ()
	) -> ProfileConnection,
}

-- The profile of one key while this server holds its session.
export type StoredProfile = {
	-- Reason: what was saved, of whatever version; Rules/ProfileRules.migrate reads it.
	read Data: any,
	-- What the store holds as far as this server knows: what the session started with, then what
	-- each call that got through left there. A copy: changing Data does not change it.
	-- Reason: as Data, whatever some version saved.
	read LastSavedData: any,
	-- When the store created the profile, in seconds since the Unix epoch; 0 when it does not know.
	read FirstSessionTime: number,
	-- Fires right before OnSessionEnd when the store ends the session with a last save. It does not
	-- fire when the store finds out that another server already took the profile without asking.
	read OnLastSave: ProfileReasonSignal,
	-- Fires when the session ends for any reason: this server asked, another one took it, or the
	-- server is closing.
	read OnSessionEnd: ProfileSignal,
	-- Fires with LastSavedData after a save that got through; one that failed says nothing. The last
	-- save fires it too, after OnSessionEnd. When another server already took the profile it brings
	-- the data of that server: only the data itself says whether something was saved.
	read OnAfterSave: ProfileSavedSignal,
	read IsActive: (self: StoredProfile) -> boolean,
	read Reconcile: (self: StoredProfile) -> (),
	read AddUserId: (self: StoredProfile, userId: number) -> (),
	-- Saves for the last time and releases the session. Does not yield.
	read EndSession: (self: StoredProfile) -> (),
	-- Starts a save now. Does not yield and does not report how it ended.
	read Save: (self: StoredProfile) -> (),
	-- Calls `reader`, in a thread of its own, with each message left on the profile, those there were
	-- included. One whose `processed` was called leaves with the next save; the others stay.
	-- Reason: a message is whatever some version left.
	read MessageHandler: (
		self: StoredProfile,
		reader: (message: unknown, processed: () -> ()) -> ()
	) -> (),
}

export type StartSessionParams = {
	-- Asked by the store while it tries: true makes it give up and return nil.
	read Cancel: (() -> boolean)?,
}

export type ProfileStore = {
	-- True once the server started closing (the store's own BindToClose): every start returns nil
	-- from then on. The real store keeps it on its module table, which each store reads through.
	read IsClosing: boolean,
	-- Yields. Returns nil when the session could not be started, at once when the server is closing;
	-- throws on a key whose session is already open in this server.
	read StartSessionAsync: (
		self: ProfileStore,
		key: string,
		params: StartSessionParams?
	) -> StoredProfile?,
	-- Yields. Leaves `message` on the profile of `key`, wherever its session is open, if it is; false when
	-- the server closed before it got through.
	read MessageAsync: (self: ProfileStore, key: string, message: { [string]: string }) -> boolean,
}

-- What the store reports about itself, the signals vendor/ProfileStore.luau keeps on its module
-- table: a DataStore call that failed, a profile that could not be read and was overwritten with
-- a new one, and the store entering (true) or leaving (false) its critical state of many errors.
export type ProfileStoreEvents = {
	read OnError: StoreErrorSignal,
	read OnOverwrite: StoreOverwriteSignal,
	read OnCriticalToggle: StoreCriticalSignal,
}

export type StoreErrorSignal = {
	read Connect: (
		self: StoreErrorSignal,
		listener: (message: string, storeName: string, profileKey: string) -> ()
	) -> ProfileConnection,
}

export type StoreOverwriteSignal = {
	read Connect: (
		self: StoreOverwriteSignal,
		listener: (storeName: string, profileKey: string) -> ()
	) -> ProfileConnection,
}

export type StoreCriticalSignal = {
	read Connect: (
		self: StoreCriticalSignal,
		listener: (isCritical: boolean) -> ()
	) -> ProfileConnection,
}

return {}
