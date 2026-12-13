--!strict
-- Hand-made stand-ins for the signals vendor/ProfileStore.luau keeps on its module table, with the
-- same arguments: the store reports a failure only when a test fires one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

export type FakeStoreEvents = {
	OnError: Packages.Signal<string, string, string>,
	OnOverwrite: Packages.Signal<string, string>,
	OnCriticalToggle: Packages.Signal<boolean>,
}

local FakeStoreEvents = {}

-- Creates the three signals with nobody listening yet.
function FakeStoreEvents.new(): FakeStoreEvents
	local onError: Packages.Signal<string, string, string> = Signal.new()
	local onOverwrite: Packages.Signal<string, string> = Signal.new()
	local onCriticalToggle: Packages.Signal<boolean> = Signal.new()
	return { OnError = onError, OnOverwrite = onOverwrite, OnCriticalToggle = onCriticalToggle }
end

-- Returns `events` typed as what `ctx.deps.profileStoreEvents` holds.
function FakeStoreEvents.asEvents(events: FakeStoreEvents): Context.ProfileStoreEvents
	-- Reason: each Signal's `self` is its own class, as each of the store's signals has its own.
	return (events :: any) :: Context.ProfileStoreEvents
end

return FakeStoreEvents
