--!strict
-- Context: what a module sees of its peers through `ctx`, and the session of one player.
-- This layer cannot require the modules it describes, so each service and controller has its
-- interface type here and checks itself against it where it returns.
local Packages = require(script.Parent.Packages)
local Profile = require(script.Parent.Profile)

type Signal<T...> = Packages.Signal<T...>

export type SessionState = "loading" | "ready" | "closing"

-- Everything that belongs to one player hangs from the session and is released by its trove.
export type Session = {
	read player: Player,
	read userId: number,
	read trove: Packages.Trove,
	profile: Profile.Profile?,
	state: SessionState,
}

-- What the server receives from outside, so tests can replace it with doubles.
export type ServerDeps = {
	read players: Players,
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
	read SessionAdded: Signal<Session>,
	read SessionReady: Signal<Session>,
	read SessionClosing: Signal<Session>,
}

export type NetRouterService = ServerModule
export type PersistenceService = ServerModule
export type MovementService = ServerModule
export type WorldService = ServerModule
export type BeastsService = ServerModule
export type TripService = ServerModule

-- One field per server module, in the boot order of src/server/Main.server.luau.
export type ServerContext = {
	read deps: ServerDeps,
	read PlayerSession: PlayerSessionService,
	read NetRouter: NetRouterService,
	read Persistence: PersistenceService,
	read Movement: MovementService,
	read World: WorldService,
	read Beasts: BeastsService,
	read Trip: TripService,
}

-- A controller that only has its lifecycle so far; filled the same way as ServerModule.
export type ClientModule = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
}

export type NetClientController = ClientModule
export type InputController = ClientModule
export type BeastViewController = ClientModule
export type CarryController = ClientModule
export type AppInterface = ClientModule

-- One field per client module, in the boot order of src/client/Main.client.luau.
export type ClientContext = {
	read NetClient: NetClientController,
	read Input: InputController,
	read BeastView: BeastViewController,
	read Carry: CarryController,
	read App: AppInterface,
}

return {}
