--!strict
-- Deps: what the server receives from outside, so tests can replace it with doubles. Context
-- re-exports every type here under the same name.
local ProfileStoreTypes = require(script.Parent.ProfileStore)
local Wire = require(script.Parent.Wire)

-- What DevTools needs, present only where the server has development shortcuts: Studio and the
-- test universe (Rules/DevToolsRules.isEnabled).
export type DevToolsDeps = {
	-- Where the trial stage is built: the Workspace in the game, a folder in a test.
	read stage: Instance,
}

-- Calls `fn` each time a Humanoid jumps or dies, and returns what stops the calls.
export type HumanoidListen = (humanoid: Humanoid, fn: () -> ()) -> () -> ()

-- What happens to a character's Humanoid. The engine reports it only where it steps humanoids,
-- which the cloud place of the CI does not, so services hear it through here and tests fire it.
export type HumanoidEvents = {
	read onJumped: HumanoidListen,
	read onDied: HumanoidListen,
}

-- What the server receives from outside, so tests can replace it with doubles.
export type ServerDeps = {
	read players: Players,
	-- Seconds on a clock that only moves forward, such as `os.clock`.
	read clock: () -> number,
	-- Seconds on the clock the clients share with the server, `Workspace:GetServerTimeNow()`: every
	-- instant a client computes with, such as a sleep bar's, is measured on it (decision D53).
	-- Without it, whoever needs it falls back on `clock`.
	read serverTime: (() -> number)?,
	-- Seconds since the Unix epoch, `os.time` in the game: when the pen was last settled is saved
	-- on it (decision D63). Optional because only Pen needs it, and Pen refuses to boot without it:
	-- no other clock gives a time that means the same on the next server.
	read wallTime: (() -> number)?,
	-- The seed of the server's randomness, such as where beasts spawn. Without it, 1.
	read seed: number?,
	-- Fires once per frame: `RunService.Heartbeat` in the game, a Signal that a test fires by hand.
	read frame: Wire.FrameSignal,
	read net: Wire.ServerTransport,
	-- Jumps and deaths of Humanoids: Infra/HumanoidEvents in the game, a double in a test.
	read humanoidEvents: HumanoidEvents,
	-- Optional so that a test of a module that never saves can leave it out; Persistence refuses
	-- to boot without it.
	read profileStore: ProfileStoreTypes.ProfileStore?,
	-- What the store reports about itself: the signals of vendor/ProfileStore.luau in the game,
	-- Signals a test fires. Without them Persistence hears nothing of it.
	read profileStoreEvents: ProfileStoreTypes.ProfileStoreEvents?,
	-- Where World builds the map: the Workspace in the game, a folder in a test. Optional so that
	-- a test that needs no map can leave it out; World then builds nothing.
	read worldRoot: Instance?,
	-- Under which instance PlayerInput puts a player's input actions: the Player itself in the
	-- game, a folder in a test. Without it PlayerInput builds nothing (decision D61).
	read inputOwnerOf: ((player: Player) -> Instance)?,
	-- nil in a published server of any universe but the test one: DevTools then does nothing.
	read devTools: DevToolsDeps?,
}

return {}
