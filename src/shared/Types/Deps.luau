--!strict
-- Deps: what the server receives from outside, so tests can replace it with doubles. Context
-- re-exports every type here under the same name.
local Analytics = require(script.Parent.Analytics)
local Badge = require(script.Parent.Badge)
local Gift = require(script.Parent.Gift)
local Live = require(script.Parent.Live)
local ProfileStoreTypes = require(script.Parent.ProfileStore)
local Shop = require(script.Parent.Shop)
local Wire = require(script.Parent.Wire)

-- What DevTools needs, present only where the server has development shortcuts: Studio and the
-- test universe (Rules/DevToolsRules.isEnabled).
export type DevToolsDeps = {
	-- Where the trial stage is built: the Workspace in the game, a folder in a test.
	read stage: Instance,
	-- What the next trial purchase does (decision D93): `nextMode` changes it and returns the new
	-- one. Without it there are no trial purchases.
	read purchases: { read nextMode: () -> string }?,
}

-- Calls `fn` each time a Humanoid jumps or dies, and returns what stops the calls.
export type HumanoidListen = (humanoid: Humanoid, fn: () -> ()) -> () -> ()

-- What happens to a character's Humanoid. The engine reports it only where it steps humanoids,
-- which the cloud place of the CI does not, so services hear it through here and tests fire it.
export type HumanoidEvents = {
	read onJumped: HumanoidListen,
	read onDied: HumanoidListen,
	-- Whether its player pushes to walk now, whatever its WalkSpeed: 0 when not and 1 when they do.
	-- The engine gave 1 for a push of 0.6 too, so how hard they push does not show.
	read pushOf: (humanoid: Humanoid) -> number,
}

-- Where the best score of each player is kept: Infra/ScoreStore in the game.
export type ScoreStore = {
	-- Keeps under `key` the higher of `score` and what it held, and returns it. Yields, and throws when
	-- the store fails.
	read raise: (key: string, score: number) -> number,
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
	-- What the shop sells through, by key: Infra/Marketplace in the game. Without it nothing is for
	-- sale.
	read marketplace: Shop.Marketplace?,
	-- Where the analytics go. Without it nothing is measured.
	read analytics: Analytics.Sink?,
	-- Calls `fn` once the player sees the game, and returns what stops waiting:
	-- Infra/PlayerPresence in the game. Without it, whoever needs it calls at once.
	read whenConnected: ((player: Player, fn: () -> ()) -> () -> ())?,
	-- Shows `tag` beside the player's name in every client's chat, or none with nil.
	read setChatTag: ((player: Player, tag: string?) -> ())?,
	-- Shows a player's Speed and rebirths in Roblox's list of players: Infra/Leaderstats in the game.
	read showStats: ((player: Player, speed: number, rebirths: number) -> ())?,
	-- Where the best Speed of each player is kept. Without it none is.
	read bestSpeeds: ScoreStore?,
	-- Roblox's badges, by name: Infra/BadgeDesk in the game. Without it nobody gets one.
	read badges: Badge.Desk?,
	-- Where the gift codes are: Infra/LiveConfig in the game. Without it there are none.
	read giftCodes: Gift.CodeSource?,
	-- What the team switched off, by key of Config/Switches: Infra/LiveConfig in the game. Without it nothing is.
	read switches: Live.Source?,
	-- Who invited the player to the game, as Roblox says it: a UserId, or 0 or nil for nobody. Without it
	-- no friend counts.
	read referrerOf: ((player: Player) -> unknown)?,
	-- How often a mother runs after who takes her beast, from 0 to 1 (spec 009, L). Without it, as
	-- Config/Guards says.
	read guards: number?,
}

return {}
