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

-- The profile of one key while this server holds its session.
export type StoredProfile = {
	-- Reason: what was saved, of whatever version; Rules/ProfileRules.migrate reads it.
	read Data: any,
	-- When the store created the profile, in seconds since the Unix epoch; 0 when it does not know.
	read FirstSessionTime: number,
	-- Fires right before OnSessionEnd when the store ends the session with a last save. It does not
	-- fire when the store finds out that another server already took the profile without asking.
	read OnLastSave: ProfileReasonSignal,
	-- Fires when the session ends for any reason: this server asked, another one took it, or the
	-- server is closing.
	read OnSessionEnd: ProfileSignal,
	read IsActive: (self: StoredProfile) -> boolean,
	read Reconcile: (self: StoredProfile) -> (),
	read AddUserId: (self: StoredProfile, userId: number) -> (),
	-- Saves for the last time and releases the session. Does not yield.
	read EndSession: (self: StoredProfile) -> (),
	-- Starts a save now. Does not yield and does not report how it ended.
	read Save: (self: StoredProfile) -> (),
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
}

return {}
