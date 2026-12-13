--!strict
-- Context: what a server module sees of its peers through `ctx` and the session of one player.
-- The client's half is in ClientContext; the wire is in Wire and the profile store in
-- ProfileStore. This layer cannot require the modules it describes, so each service has its
-- interface type here and checks itself against it where it returns.
local Beast = require(script.Parent.Beast)
local Packages = require(script.Parent.Packages)
local Profile = require(script.Parent.Profile)
local ProfileStoreTypes = require(script.Parent.ProfileStore)
local Result = require(script.Parent.Result)
local TripTypes = require(script.Parent.Trip)
local Wire = require(script.Parent.Wire)

type Signal<T...> = Packages.Signal<T...>

export type SessionState = "loading" | "ready" | "closing"

-- Everything that belongs to one player hangs from the session and is released by its trove.
-- Only PlayerSession writes `profile` and `state`: a session becomes ready through its `markReady`.
export type Session = {
	read player: Player,
	read userId: number,
	read trove: Packages.Trove,
	read profile: Profile.Profile?,
	read state: SessionState,
}

-- The wire and the store of saved profiles have their own files; their types keep their names here.
export type ActionArgs = Wire.ActionArgs
export type ActionResult = Wire.ActionResult
export type StateMessage = Wire.StateMessage
export type ServerTransport = Wire.ServerTransport
export type ClientTransport = Wire.ClientTransport
export type FrameSignal = Wire.FrameSignal
export type ProfileConnection = ProfileStoreTypes.ProfileConnection
export type ProfileSignal = ProfileStoreTypes.ProfileSignal
export type LastSaveReason = ProfileStoreTypes.LastSaveReason
export type ProfileReasonSignal = ProfileStoreTypes.ProfileReasonSignal
export type StoredProfile = ProfileStoreTypes.StoredProfile
export type StartSessionParams = ProfileStoreTypes.StartSessionParams
export type ProfileStore = ProfileStoreTypes.ProfileStore

export type ActionHandler = (session: Session, args: ActionArgs) -> ActionResult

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
	-- The seed of the server's randomness, such as where beasts spawn. Without it, 1.
	read seed: number?,
	-- Fires once per frame: `RunService.Heartbeat` in the game, a Signal that a test fires by hand.
	read frame: FrameSignal,
	read net: ServerTransport,
	-- Jumps and deaths of Humanoids: Infra/HumanoidEvents in the game, a double in a test.
	read humanoidEvents: HumanoidEvents,
	-- Optional so that a test of a module that never saves can leave it out; Persistence refuses
	-- to boot without it.
	read profileStore: ProfileStore?,
	-- Where World builds the map: the Workspace in the game, a folder in a test. Optional so that
	-- a test that needs no map can leave it out; World then builds nothing.
	read worldRoot: Instance?,
	-- Under which instance PlayerInput puts a player's input actions: the Player itself in the
	-- game, a folder in a test. Without it PlayerInput builds nothing (decision D61).
	read inputOwnerOf: ((player: Player) -> Instance)?,
	-- nil in a published server of any universe but the test one: DevTools then does nothing.
	read devTools: DevToolsDeps?,
}

-- A service that only has its lifecycle so far. The task that fills a service replaces its alias
-- below with `ServerModule & { ... }` or with a full record.
export type ServerModule = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
}

export type PlayerSessionService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	read get: (player: Player) -> Session?,
	read all: () -> { Session },
	-- Calls `listener` with every open session and then with each one that opens. A module that
	-- needs every session uses this in its `start`: SessionAdded alone misses the sessions that
	-- opened before that `start` ran.
	read observe: (listener: (session: Session) -> ()) -> Packages.Connection,
	-- The only way a session gets its profile and becomes ready. Returns false, and does nothing,
	-- when the session is no longer loading or is not the open session of its player.
	read markReady: (session: Session, profile: Profile.Profile) -> boolean,
	read SessionAdded: Signal<Session>,
	read SessionReady: Signal<Session>,
	read SessionClosing: Signal<Session>,
}

export type NetRouterService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	read handle: (name: string, handler: ActionHandler) -> (),
	-- Reason: `name`, `args` and `opId` are whatever the client sent; dispatch validates them.
	read dispatch: (
		session: Session?,
		name: unknown,
		args: unknown,
		opId: unknown
	) -> ActionResult,
}

-- The replica of each player's own state towards that player's client. Services write through
-- this interface, so the module behind it can be swapped for a library (guide, table of tools).
export type PlayerStateSync = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- Throws on a key that is not in Infra/StateKeys.
	read set: (session: Session, key: string, value: unknown) -> (),
	read snapshot: (session: Session) -> (),
	read flush: (now: number) -> (),
}

export type PersistenceService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- Starts a save of the session's profile now, without waiting for it. Returns false, and
	-- saves nothing, when the session has no profile loaded or its profile session has ended.
	read saveNow: (session: Session) -> boolean,
}
export type DevToolsService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- Adds a beast of the trial species to the player's profile and returns how many it holds.
	-- Fails with "disabled" where the server has no development shortcuts and with "not_ready"
	-- when the player has no loaded profile.
	read addBeast: (player: Player) -> Result.Result<number>,
}
export type MovementService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- Where the character of the session is, or nil while the player has no character.
	read positionOf: (session: Session) -> Vector3?,
	-- Makes the player walk at the base speed times `factor`, from now on. Throws on a factor
	-- outside the range of Config/Movement.
	read setWalkFactor: (session: Session, factor: number) -> (),
	-- Whether the player asked to sprint; forgotten when the session closes.
	read setSprint: (session: Session, on: boolean) -> (),
	read isSprinting: (session: Session) -> boolean,
	-- Moves the character of the session to `to`, if it has one.
	read teleport: (session: Session, to: CFrame) -> (),
}
export type WorldService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- The plot of the session, from 1 to Config/World.PlotCount, or nil when the row was full.
	read plotOf: (session: Session) -> number?,
	-- Whether a position is inside the delivery zone of the session's own plot.
	read isInDeliveryZone: (session: Session, position: Vector3) -> boolean,
}
export type HazardsService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- Fires when a player carrying a beast runs into a hazard, as the server sees them.
	read Bumped: Signal<Session, TripTypes.Hazard>,
}
export type BeastsService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- Makes a sleeping beast and returns its id. Throws for a species Config/Beasts does not have.
	read spawn: (speciesId: string, position: Vector3) -> string,
	-- A copy of the beast's record, or nil for an id no beast has.
	read get: (beastId: string) -> Beast.Record?,
	read all: () -> { Beast.Record },
	-- Moves the beast along an event if Rules/BeastFsm allows it; false, and no change, if not.
	read apply: (beastId: string, event: Beast.Event) -> boolean,
	-- Puts a beast down on the ground at a position.
	read moveTo: (beastId: string, position: Vector3) -> (),
	-- Names the player who carries a Carried beast, for every client to draw it in their arms.
	-- Leaving the Carried state clears it.
	read setCarrier: (beastId: string, userId: number?) -> (),
	-- Lets a carried beast go at `position`: Loose, lost by `lostBy`, and running if `awake`.
	-- false, and no change, when it cannot.
	read release: (beastId: string, position: Vector3, lostBy: number?, awake: boolean) -> boolean,
	-- Until when, on the server's clock, the player with `userId` has noticed the beast; nil when
	-- they have not.
	read noticedUntil: (beastId: string, userId: number) -> number?,
	-- Shows the mood of a carried beast on its model, for every client to draw it.
	read setMood: (beastId: string, mood: TripTypes.Mood) -> (),
}

export type TripService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- The ids of the beasts the player is carrying.
	read cargoOf: (session: Session) -> { string },
	-- Ends the trip of the session as cancelled.
	read cancel: (session: Session) -> (),
	-- How much the player carries and whether any of it is restless.
	read loadOf: (session: Session) -> TripTypes.Load,
	-- The sleep bar of each beast the player carries.
	read metersOf: (session: Session) -> { TripTypes.TripBeast },
	-- How many Calm charges the player has left.
	read calmChargesOf: (session: Session) -> number,
	read BeastLoaded: Signal<Session, string>,
	read BeastDelivered: Signal<Session, string>,
	-- Fires when a carried beast wakes up and gets away, with the beast's id.
	read BeastEscaped: Signal<Session, string>,
	read TripStarted: Signal<Session>,
	read TripEnded: Signal<Session, TripTypes.EndReason>,
}

-- Puts the game's input actions under every player; it only has its lifecycle.
export type PlayerInputService = ServerModule

-- One field per server module, in the boot order of src/server/Main.server.luau.
export type ServerContext = {
	read deps: ServerDeps,
	read PlayerSession: PlayerSessionService,
	read PlayerInput: PlayerInputService,
	read NetRouter: NetRouterService,
	read PlayerStateSync: PlayerStateSync,
	read Persistence: PersistenceService,
	read Movement: MovementService,
	read World: WorldService,
	read Hazards: HazardsService,
	read Beasts: BeastsService,
	read Trip: TripService,
	read DevTools: DevToolsService,
}

return {}
