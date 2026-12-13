--!strict
-- Context: what a module sees of its peers through `ctx`, and the session of one player.
-- This layer cannot require the modules it describes, so each service and controller has its
-- interface type here and checks itself against it where it returns.
local Beast = require(script.Parent.Beast)
local Packages = require(script.Parent.Packages)
local Profile = require(script.Parent.Profile)
local Result = require(script.Parent.Result)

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

-- Reason: the arguments of an action cross the wire; its schema in Infra/Net/Actions says what
-- is inside, and NetRouter has checked them against it before a handler sees them.
export type ActionArgs = { [string]: any }

-- The answer to an action. Its value crosses the wire, so whoever reads it checks what it is.
export type ActionResult = Result.Result<unknown>

export type ActionHandler = (session: Session, args: ActionArgs) -> ActionResult

-- What the server tells one client about that player's own state: PlayerStateSync builds it and
-- ClientState reads it. Whoever reads a value checks what it is.
export type StateMessage = {
	-- The new value of each key that changed and still has one.
	read values: { [string]: unknown },
	-- The keys that lost their value, which a table cannot carry as nil.
	read cleared: { string },
}

-- The server's end of the wire. Infra/Net builds the real one over the remotes; tests pass a double.
export type ServerTransport = {
	-- Sets the function that answers every client action. What a client sends is unchecked.
	read onAction: (
		answer: (player: Player, name: unknown, args: unknown, opId: unknown) -> ActionResult
	) -> (),
	read sendState: (player: Player, payload: unknown) -> (),
	read sendNotice: (player: Player, payload: unknown) -> (),
}

-- The client's end of the wire. `onState` and `onNotice` return the function that stops listening.
export type ClientTransport = {
	-- Asks the server and yields until it answers. Throws when the call does not get through.
	read invokeAction: (name: string, args: ActionArgs, opId: string) -> unknown,
	read onState: (listener: (payload: unknown) -> ()) -> () -> (),
	read onNotice: (listener: (payload: unknown) -> ()) -> () -> (),
}

-- A signal that fires with the seconds since the frame before.
export type FrameSignal = RBXScriptSignal<number> | Signal<number>

-- What Persistence uses of the store of saved profiles. The game passes what `ProfileStore.New`
-- returns (vendor/ProfileStore.luau), which this layer cannot require; tests pass FakeProfileStore.
export type ProfileConnection = {
	read Disconnect: (self: ProfileConnection) -> (),
}

export type ProfileSignal = {
	read Connect: (self: ProfileSignal, listener: () -> ()) -> ProfileConnection,
}

-- The profile of one key while this server holds its session.
export type StoredProfile = {
	-- Reason: what was saved, of whatever version; Rules/ProfileRules.migrate reads it.
	read Data: any,
	-- When the store created the profile, in seconds since the Unix epoch; 0 when it does not know.
	read FirstSessionTime: number,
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
	-- Yields. Returns nil when the session could not be started; throws on a key whose session is
	-- already open in this server.
	read StartSessionAsync: (
		self: ProfileStore,
		key: string,
		params: StartSessionParams?
	) -> StoredProfile?,
}

-- What DevTools needs, present only where the server has development shortcuts: Studio and the
-- test universe (Rules/DevToolsRules.isEnabled).
export type DevToolsDeps = {
	-- Where the trial stage is built: the Workspace in the game, a folder in a test.
	read stage: Instance,
}

-- What the server receives from outside, so tests can replace it with doubles.
export type ServerDeps = {
	read players: Players,
	-- Seconds on a clock that only moves forward, such as `os.clock`.
	read clock: () -> number,
	-- Fires once per frame: `RunService.Heartbeat` in the game, a Signal that a test fires by hand.
	read frame: FrameSignal,
	read net: ServerTransport,
	-- Optional so that a test of a module that never saves can leave it out; Persistence refuses
	-- to boot without it.
	read profileStore: ProfileStore?,
	-- Where World builds the map: the Workspace in the game, a folder in a test. Optional so that
	-- a test that needs no map can leave it out; World then builds nothing.
	read worldRoot: Instance?,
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
}

export type TripService = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
	-- The ids of the beasts the player is carrying.
	read cargoOf: (session: Session) -> { string },
	read BeastLoaded: Signal<Session, string>,
	read BeastDelivered: Signal<Session, string>,
}

-- One field per server module, in the boot order of src/server/Main.server.luau.
export type ServerContext = {
	read deps: ServerDeps,
	read PlayerSession: PlayerSessionService,
	read NetRouter: NetRouterService,
	read PlayerStateSync: PlayerStateSync,
	read Persistence: PersistenceService,
	read Movement: MovementService,
	read World: WorldService,
	read Beasts: BeastsService,
	read Trip: TripService,
	read DevTools: DevToolsService,
}

-- What the client receives from outside, so tests can replace it with doubles.
export type ClientDeps = {
	read net: ClientTransport,
	-- Under which instance Input builds the engine's input actions: the local Player in the game,
	-- a folder in a test. Optional for the tests of the other controllers; Input refuses to boot
	-- without it.
	read inputOwner: Instance?,
	-- Under which instance App mounts the interface: the PlayerGui in the game, a folder in a
	-- test. Optional for the tests of the controllers; App then mounts nothing.
	read guiRoot: Instance?,
	-- Fires before every rendered frame: `RunService.PreRender` in the game, a Signal that a test
	-- fires by hand. It drives the one loop of UI/Motion; without it nothing spins or pulses.
	read frame: FrameSignal?,
	-- Where BeastView and Carry put the blocks they draw: the Workspace in the game, a folder in a
	-- test. Without it they draw nothing, but still know where every beast is.
	read worldRoot: Instance?,
	-- Where the local character stands, or nil while it has none.
	read ownPosition: (() -> Vector3?)?,
	-- Where the camera is, or nil while there is none.
	read cameraPosition: (() -> Vector3?)?,
	-- The root part of the character of the player with that UserId, or nil while there is none.
	read rootOf: ((userId: number) -> BasePart?)?,
	-- Seconds on a clock that only moves forward: `os.clock` in the game, a FakeClock in a test.
	read clock: (() -> number)?,
}

-- A controller that only has its lifecycle so far; filled the same way as ServerModule.
export type ClientModule = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
}

export type NetClientController = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
	read request: (name: string, args: ActionArgs?) -> ActionResult,
}

-- The player's own state as the server last sent it. It has no way to write: the interface reads
-- it and sends intents to a controller. `get` and `changed` throw on a key outside Infra/StateKeys.
export type ClientState = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
	read get: (key: string) -> unknown,
	-- Fires with the new value of `key`, or with nil when the key lost it.
	read changed: (key: string) -> Signal<unknown>,
}

-- What the player can ask for besides moving.
export type GameAction = "Capture" | "Sprint" | "Calm"

export type InputController = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
	-- Each fires once per press, whatever the device: when it begins and when it ends.
	read ActionBegan: Signal<GameAction>,
	read ActionEnded: Signal<GameAction>,
	-- Makes a button of the interface press and release an action, for touch screens.
	read bindButton: (action: GameAction, button: GuiButton) -> (),
}
export type BeastViewController = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
	-- The id of the nearest beast the local player can capture: Sleeping or Loose, with its body
	-- streamed in, within Config/Trip.CaptureDistance. nil when there is none.
	read nearestCapturable: () -> string?,
	-- The state of the beast with that id as the server last showed it, or nil when unknown.
	read stateOf: (beastId: string) -> Beast.State?,
	-- Every model of a Carried beast with a carrier, and that carrier's UserId.
	read carried: () -> { [Model]: number },
}

export type CarryController = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
	-- How many more beasts the local player's arms can take.
	read freeSlots: () -> number,
	-- What the Capture action does: pressing starts a capture of the nearest capturable beast,
	-- releasing before the hold is over cancels it.
	read beginCapture: () -> (),
	read endCapture: () -> (),
	-- Whether Capture has something to do: a capture in progress, or a beast in reach and a free arm.
	read canCapture: () -> boolean,
	read CapturableChanged: Signal<boolean>,
	-- Fires with how much of the hold is done, from 0 to 1, and with 0 when a capture ends.
	read CaptureProgress: Signal<number>,
}

-- What a mounted screen hands back: its root and the way to take it down.
export type ScreenHandle = {
	read instance: Instance,
	read destroy: () -> (),
}

-- The HUD stays on screen while the player plays; a panel opens over it.
export type ScreenLayer = "hud" | "panel"

export type Screen = {
	read name: string,
	read layer: ScreenLayer,
	-- Builds the screen under `parent`, the root of its layer, with the pieces of UI/Primitives.
	read build: (parent: Instance, ctx: ClientContext) -> ScreenHandle,
}

export type AppInterface = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
	-- The only place where a screen is registered: App mounts each one in its layer.
	read screens: { Screen },
	-- The scale of a layer on a screen of `size` real px, within the limits of the Theme.
	read scaleFor: (size: Vector2) -> number,
}

-- One field per client module, in the boot order of src/client/Main.client.luau.
export type ClientContext = {
	read deps: ClientDeps,
	read NetClient: NetClientController,
	read ClientState: ClientState,
	read Input: InputController,
	read BeastView: BeastViewController,
	read Carry: CarryController,
	read App: AppInterface,
}

return {}
