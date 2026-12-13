--!strict
-- Context: what a server module sees of its peers through `ctx`. The client's half is in
-- ClientContext; the session is in Session, the server's dependencies in Deps, the wire in Wire
-- and the profile store in ProfileStore. This layer cannot require the modules it describes, so
-- each service has its interface type here and checks itself against it where it returns.
local Beast = require(script.Parent.Beast)
local Deps = require(script.Parent.Deps)
local Economy = require(script.Parent.Economy)
local Packages = require(script.Parent.Packages)
local Profile = require(script.Parent.Profile)
local ProfileStoreTypes = require(script.Parent.ProfileStore)
local Result = require(script.Parent.Result)
local SessionTypes = require(script.Parent.Session)
local TripTypes = require(script.Parent.Trip)
local Wire = require(script.Parent.Wire)

type Signal<T...> = Packages.Signal<T...>

-- The session and the server's dependencies have their own files; their types keep their names.
export type SessionState = SessionTypes.SessionState
export type Session = SessionTypes.Session
export type DevToolsDeps = Deps.DevToolsDeps
export type HumanoidListen = Deps.HumanoidListen
export type HumanoidEvents = Deps.HumanoidEvents
export type ServerDeps = Deps.ServerDeps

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
export type ProfileStoreEvents = ProfileStoreTypes.ProfileStoreEvents

export type ActionHandler = (session: Session, args: ActionArgs) -> ActionResult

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
	-- Moves a ready session to closing while its player is still here, once the store ended its
	-- profile session; any other session is left as it is (decision D68).
	read markEnded: (session: Session) -> (),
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
	-- Adds 10,000 coins to the coins on the player's pen and returns how many it holds now
	-- (conflict C14). Fails as addBeast does.
	read addCoins: (player: Player) -> Result.Result<number>,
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
	-- Fires when the watch puts a player back where the server last saw them.
	read PutBack: Signal<Session>,
}
export type WorldService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- The plot of the session, from 1 to Config/World.PlotCount, or nil when the row was full.
	read plotOf: (session: Session) -> number?,
	-- Whether a position is inside the delivery zone of the session's own plot.
	read isInDeliveryZone: (session: Session, position: Vector3) -> boolean,
	-- Whether a position is on the collect plate of the session's own plot (decision D62).
	read isOnCollectPlate: (session: Session, position: Vector3) -> boolean,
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
	-- Makes a sleeping beast, with the mutation it is given, and returns its id. It rolls no
	-- mutation itself (decision D67). Throws for a species Config/Beasts does not have.
	read spawn: (speciesId: string, position: Vector3, mutation: Beast.Mutation?) -> string,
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

-- The only module that changes a player's coins.
export type WalletService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	read balanceOf: (session: Session) -> number,
	-- Adds `delta` to the balance and returns the new one. Fails, and changes nothing, when the
	-- balance would go below 0 or the session has no profile.
	read change: (
		session: Session,
		delta: number,
		reason: Economy.CoinReason
	) -> Result.Result<number>,
	-- Fires after each change with the delta, its reason and the new balance.
	read CoinsChanged: Signal<Session, number, Economy.CoinReason, number>,
}

-- The levels of the upgrades a player bought with coins and what they give.
export type UpgradesService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	read levelOf: (session: Session, name: Economy.UpgradeName) -> number,
	-- What the upgrade gives at the player's level, as Rules/UpgradeRules computes it.
	read effect: (session: Session, name: Economy.UpgradeName) -> number,
	-- Fires after a purchase with the upgrade and its new level.
	read UpgradeBought: Signal<Session, Economy.UpgradeName, number>,
}

-- The pen of each player: its beasts, the coins they make and the plate that collects them.
export type PenService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	read entriesOf: (session: Session) -> { Economy.PenEntry },
	read capacityOf: (session: Session) -> number,
	-- Puts a beast in the pen; false, and no change, when it is full.
	read admit: (session: Session, entry: Economy.PenEntry) -> boolean,
	-- Sells the beast at `index` when it is `expected` and returns the coins it paid.
	read sell: (
		session: Session,
		index: number,
		expected: Economy.PenEntry
	) -> Result.Result<number>,
	-- Brings the coins on the pen up to now at the current rate.
	read settle: (session: Session) -> (),
	read uncollectedOf: (session: Session) -> Economy.Uncollected,
	-- Coins per second the pen makes now.
	read rateOf: (session: Session) -> number,
	-- Moves the whole coins on the pen to the balance and returns how many it moved.
	read collect: (session: Session) -> number,
	-- Adds `amount` coins to the coins on the pen.
	read credit: (session: Session, amount: number) -> (),
	read PenChanged: Signal<Session>,
	-- Fires after a collect that moved coins, with how many.
	read Collected: Signal<Session, number>,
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
	read Wallet: WalletService,
	read Upgrades: UpgradesService,
	read Movement: MovementService,
	read World: WorldService,
	read Hazards: HazardsService,
	read Beasts: BeastsService,
	read Pen: PenService,
	read Trip: TripService,
	read DevTools: DevToolsService,
}

return {}
