--!strict
-- ClientContext: what a client module sees of its peers through `ctx`. Each controller, the
-- client state and App check themselves against their interface type here where they return.
local Beast = require(script.Parent.Beast)
local Context = require(script.Parent.Context)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- What the client receives from outside, so tests can replace it with doubles.
export type ClientDeps = {
	read net: Context.ClientTransport,
	-- Under which instance Input builds the engine's input actions: the local Player in the game,
	-- a folder in a test. Optional for the tests of the other controllers; Input refuses to boot
	-- without it.
	read inputOwner: Instance?,
	-- Under which instance App mounts the interface: the PlayerGui in the game, a folder in a
	-- test. Optional for the tests of the controllers; App then mounts nothing.
	read guiRoot: Instance?,
	-- Fires before every rendered frame: `RunService.PreRender` in the game, a Signal that a test
	-- fires by hand. It drives the one loop of UI/Motion; without it nothing spins or pulses.
	read frame: Context.FrameSignal?,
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
	read request: (name: string, args: Context.ActionArgs?) -> Context.ActionResult,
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
	-- Lets go of an action if anything holds it down, such as a button hidden under a finger.
	read release: (action: GameAction) -> (),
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
	-- A new block drawing of a beast, named `name` and without a parent: the caller owns it.
	read buildDrawing: (name: string) -> Model,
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
