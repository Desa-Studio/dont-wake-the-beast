--!strict
-- ClientContext: what a client module sees of its peers through `ctx`. Each controller, the
-- client state and App check themselves against their interface type here where they return.
local Beast = require(script.Parent.Beast)
local BiomeTypes = require(script.Parent.Biome)
local CarryTypes = require(script.Parent.Carry)
local CartTypes = require(script.Parent.Cart)
local ChatTypes = require(script.Parent.ChatWindow)
local CollectionTypes = require(script.Parent.Collection)
local Context = require(script.Parent.Context)
local Creature = require(script.Parent.Creature)
local Economy = require(script.Parent.Economy)
local GoalTypes = require(script.Parent.Goal)
local InputTypes = require(script.Parent.Input)
local MapPiece = require(script.Parent.MapPiece)
local MomentsTypes = require(script.Parent.Moments)
local NightTypes = require(script.Parent.Night)
local Packages = require(script.Parent.Packages)
local PosesTypes = require(script.Parent.Poses)
local Progress = require(script.Parent.Progress)
local SettingsTypes = require(script.Parent.Settings)
local ShopTypes = require(script.Parent.Shop)
local TreadmillModel = require(script.Parent.TreadmillModel)
local TripTypes = require(script.Parent.Trip)
local TutorialTypes = require(script.Parent.Tutorial)
local WonderTypes = require(script.Parent.Wonder)
local WorldViews = require(script.Parent.WorldViews)

type Signal<T...> = Packages.Signal<T...>

export type ChatWindow = ChatTypes.ChatWindow

-- What the client receives from outside, so tests can replace it with doubles.
export type ClientDeps = {
	read net: Context.ClientTransport,
	-- Under which instance the server puts the engine's input actions, which Input follows: the
	-- local Player in the game, a folder in a test (decision D61). Optional for the tests of the
	-- other controllers; Input refuses to boot without it.
	read inputOwner: Instance?,
	-- Under which instance the client puts the actions of the interface, never the Player. Without it
	-- the interface has no keys.
	read interfaceOwner: Instance?,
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
	-- Where a point of the world is on the screen, in real px as an AbsolutePosition; nil behind the camera.
	read toScreen: ((point: Vector3) -> Vector2?)?,
	read film: ((at: CFrame?) -> boolean)?, -- The camera there, or back. False: less motion.
	read bring: ((place: Vector3) -> ())?, -- Asks for the world around a place too far to be here.
	-- The root part of the character of the player with that UserId, or nil while there is none.
	read rootOf: ((userId: number) -> BasePart?)?,
	read players: (() -> { [number]: Instance })?, -- All of the server, by UserId.
	-- Seconds on a clock that only moves forward: `os.clock` in the game, a FakeClock in a test.
	read clock: (() -> number)?,
	-- Seconds on the clock the client shares with the server, `Workspace:GetServerTimeNow()`: the
	-- one every instant the server sends is measured on (decision D53).
	read serverTime: (() -> number)?,
	-- The UserId of the local player.
	read userId: number?,
	-- The asset id of each sound Audio plays, by name: UI/Assets.Sounds in the game, a table in a
	-- test. Without it Audio plays nothing.
	read sounds: { [string]: string }?,
	-- Shows or hides the engine's touch controls, `GuiService.TouchControlsEnabled` in the game:
	-- a panel hides them while it is open. Without it, they stay as they are.
	read setTouchControls: ((on: boolean) -> ())?,
	-- Folds Roblox's list of players, which the player may open again. Without it, it stays as it is.
	read foldPlayerList: (() -> ())?,
	-- The creatures that have a model of their own, by species: Config/Creatures in the game.
	-- Without them, or without `createMeshPart`, every beast is drawn with its blocks.
	read creatures: { [string]: Creature.Creature }?,
	-- Makes the part of a mesh; it yields. `AssetService:CreateMeshPartAsync` in the game, a
	-- plain part in a test.
	read createMeshPart: ((meshId: string) -> BasePart)?,
	-- Brings those pictures before they show and says whether they all came; it yields.
	read preload: ((ids: { string }) -> boolean)?,
	-- The pieces of the voxel map, by name, and the treadmills, by level: Config/MapPieces and
	-- TreadmillModels in the game. Without `createMeshPart`, the server's map and treadmills of blocks,
	-- and a level without a model is an icon in the panels.
	read mapPieces: { [string]: MapPiece.MapPiece }?,
	read treadmillModels: { [number]: TreadmillModel.TreadmillModel }?,
	-- What a piece that the game colours wears: the studs, whose Color is the one it is given.
	read pieceTint: SurfaceAppearance?,
	-- The light of the place, whose changes only this client sees: `Lighting` in the game.
	read lighting: Lighting?,
	-- The Robux price of a product, or of a pass, for this player; it yields and may throw.
	read priceOf: ((id: number, isPass: boolean) -> number?)?,
	-- The tag the player with that UserId shows in the chat, or nil without one.
	read chatTagOf: ((userId: number) -> string?)?,
	-- Shows each message with the prefix `prefixOf` gives it, if any: Infra/ChatPrefix in the game.
	read setChatPrefix: ((prefixOf: (userId: number, prefix: string) -> string?) -> ())?,
	-- Infra/ChatWindow in the game. Without it, the chat stays where Roblox puts it.
	read chat: ChatWindow?,
	-- The quality level saved on this device, from 1 to 10, or nil when Roblox picks it.
	read savedQuality: (() -> number?)?,
	-- Whether the window of the game has the focus; nil until Roblox first tells, as on a phone.
	read isFocused: (() -> boolean?)?,
	-- The device the player uses now, and a signal of its changes: it returns how to stop listening.
	read preferredInput: (() -> Enum.PreferredInput)?,
	read onPreferredInput: ((listener: () -> ()) -> () -> ())?,
	-- What the player moves the interface with, the window losing the focus, and the player pressing
	-- anything or moving a stick or the wheel, each time: each returns how to stop listening.
	read onInputUsed: ((listener: (kind: InputTypes.InputKind) -> ()) -> () -> ())?,
	read onWindowBlur: ((listener: () -> ()) -> () -> ())?,
	read onInputTaken: ((listener: () -> ()) -> () -> ())?,
	-- Whether the engine is playing again the last steps, which the server corrected.
	read isResimulating: (() -> boolean)?,
	-- How a key or a button is called, and its picture.
	read keyText: ((key: Enum.KeyCode) -> string)?,
	read keyImage: ((key: Enum.KeyCode) -> string)?,
	-- Moves the focus of the gamepad to `object`, or lets it go with nil; and where it is.
	read select: ((object: GuiObject?) -> ())?,
	read selected: (() -> GuiObject?)?,
}

-- The lifecycle every client module has. Each controller below is `ClientModule & { ... }` with
-- its own fields only, the same way as ServerModule.
export type ClientModule = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
}

export type NetClientController = ClientModule & {
	read request: (name: string, args: Context.ActionArgs?) -> Context.ActionResult,
	-- The same under an `opId` of the caller, who may repeat it; also returns whether the server answered.
	read send: (
		name: string,
		args: Context.ActionArgs?,
		opId: string
	) -> (Context.ActionResult, boolean),
	-- Fires with each notice the server sent about the local player's trip, once checked.
	read Noticed: Signal<TripTypes.Notice>,
	-- Fires with each notice about something the player bought, once checked.
	read PurchaseNoticed: Signal<ShopTypes.PurchaseNotice>,
}

-- The player's own state as the server last sent it. It has no way to write: the interface reads
-- it and sends intents to a controller. `get` and `changed` throw on a key outside Infra/StateKeys.
export type ClientState = ClientModule & {
	read get: (key: string) -> unknown,
	-- Fires with the new value of `key`, or with nil when the key lost it.
	read changed: (key: string) -> Signal<unknown>,
}

-- What the player asks for and with which device; what each is, is in Types/Input.
export type GameAction = InputTypes.GameAction
export type InterfaceAction = InputTypes.InterfaceAction
export type PanelName = InputTypes.PanelName
export type Device = InputTypes.Device
export type InputKind = InputTypes.InputKind
export type InputController = ClientModule & InputTypes.InputApi

-- A sleeping beast near the camera, and the server's body of it, which a mark over it adorns.
export type NearBeast = {
	read id: string,
	read species: string,
	-- The mutation the server shows on it, or nil without one.
	read mutation: string?,
	-- The size the server shows on it, or nil when it is a normal one.
	read size: string?,
	-- The biome it wandered into, for a stray (spec 007).
	read stray: string?,
	read position: Vector3,
	read body: BasePart,
	-- How far over the middle of its body its drawing reaches, at its size.
	read top: number,
}

-- The least and the greatest corners of a drawing, from its pivot along its axes.
export type Box = { read low: Vector3, read high: Vector3 }

-- A drawing of a beast that a peer asks BeastView for.
export type DrawingSpec = {
	read name: string,
	read species: string?,
	read mutation: string?,
	-- The `Size` attribute as the server wrote it; unknown is drawn normal.
	read size: string?,
	-- The clip it plays from the start; without one it stays still and asleep.
	read clip: string?,
}

export type BeastViewController = ClientModule & {
	-- The id of the nearest beast the local player can capture: Sleeping or Loose, with its body
	-- streamed in, within Config/Trip.CaptureDistance. nil when there is none.
	read nearestCapturable: () -> string?,
	-- The state of the beast with that id as the server last showed it, or nil when unknown.
	read stateOf: (beastId: string) -> Beast.State?,
	-- Every model of a Carried beast with a carrier, and that carrier's UserId.
	read carried: () -> { [Model]: number },
	-- The Sleeping beasts with a body and a species within `radius` studs of the camera.
	read sleepingNear: (radius: number) -> { NearBeast },
	-- A new drawing of the beast `spec` says, without a parent: the caller owns it and destroys
	-- it. Its Model:GetScale() is the scale of its size; a caller with less room scales it from
	-- there with ScaleTo, and what moves in it follows.
	read buildDrawing: (spec: DrawingSpec) -> Model,
	-- Whether a beast of `species`, with a mutation or without one, is drawn as its creature now. Its
	-- meshes take a moment to arrive: a drawing asked for before that is of blocks for good. One of a
	-- mutation whose own meshes come later changes by itself, in place: see `Dressed`.
	read isCreature: (species: string?) -> boolean,
	-- Has a drawing built with a clip play `clip`. One of blocks has no clips: it breathes and
	-- blows its bubble in `Sleep` and is still in any other. A still drawing stays still.
	read playDrawing: (drawing: Model, clip: string) -> (),
	-- The box of a drawing built with a clip as its creature stands, at the scale the drawing has now;
	-- nil for one of blocks, which has the same shape awake and asleep.
	read standingBox: (drawing: Model) -> Box?,
	-- How much of every drawing shows from now on, of those there are and of the new ones.
	read setDetail: (detail: Creature.Detail) -> (),
	-- The drawing of a beast that lies in the world, or nil while it has none.
	read drawingOf: (model: Model) -> Model?,
	-- The box of what shows of a drawing as it is now.
	read boxOf: (drawing: Model) -> Box,
	-- How many times its size the beast of `model` was drawn asleep when somebody took it, told once.
	read takeColossus: (model: Model) -> number,
	-- Every Loose beast the local player may catch, with its body: not the ones they lost.
	read catchable: () -> { [Model]: BasePart },
	-- Shakes the drawing of `model` for `seconds`, as a beast in a tantrum.
	read shake: (model: Model, seconds: number) -> (),
	-- Fires with the model of a carried beast that got away awake, once its drawing is in the
	-- world.
	read Escaped: Signal<Model>,
	-- Fires with a drawing, of whoever owns it, that has just changed into its mutation: its box is
	-- another, mostly a bigger one.
	read Dressed: Signal<Model>,
}

-- What takes a beast in the arms: its functions are in Types/Carry.
export type CarryController = ClientModule & CarryTypes.CarryApi

-- What the trip HUD reads and asks for: the cargo, the Calm, Sprint and whom to help.
export type TripControlsController = ClientModule & {
	read cargo: () -> { TripTypes.TripBeast },
	read calmCharges: () -> number,
	-- The Calm in progress, or nil when there is none.
	read calm: () -> TripTypes.CalmView?,
	read sprinting: () -> boolean,
	-- The UserId of the player a Calm would help, or nil when it would calm the local player.
	read helpTarget: () -> number?,
	-- What the Calm action does: asks the server for a Calm, for the help target if there is one.
	read beginCalm: () -> (),
	read CargoChanged: Signal<{ TripTypes.TripBeast }>,
	read CalmChanged: Signal<TripTypes.CalmView?>,
	read CalmChargesChanged: Signal<number>,
	read SprintChanged: Signal<boolean>,
	read HelpTargetChanged: Signal<number?>,
	-- Fires with the code of why a Calm the player asked for does not start.
	read CalmRefused: Signal<string>,
}

-- What the economy HUD and panels read and ask for: its functions are in Types/Economy.
export type EconomyControlsController = ClientModule & Economy.EconomyControlsApi

-- What the progress HUD and the rebirth panel read and ask for: its functions are in
-- Types/Progress.
export type ProgressControlsController = ClientModule & Progress.ProgressControlsApi

-- What the cart HUD reads and asks for, and what the biomes panel and the Legendary announcement
-- read and ask for: their functions are in Types/Cart and Types/Biome.
export type CartControlsController = ClientModule & CartTypes.CartControlsApi
export type BiomeControlsController = ClientModule & BiomeTypes.BiomeControlsApi

-- What the shop panel, the Second Chance button and the hints of the tutorial read and ask for:
-- their functions are in Types/Shop and Types/Tutorial.
export type ShopControlsController = ClientModule & ShopTypes.ShopControlsApi
export type TutorialViewController = ClientModule & TutorialTypes.TutorialViewApi

-- What the collection and the settings panels read and ask for: their functions are in
-- Types/Collection and Types/Settings.
export type CollectionControlsController = ClientModule & CollectionTypes.CollectionControlsApi
export type SettingsControlsController = ClientModule & SettingsTypes.SettingsControlsApi

-- What the player is asked to do once the tutorial is over (spec 006): its functions are in Types/Goal.
export type GoalControlsController = ClientModule & GoalTypes.GoalControlsApi

-- The rare beasts that sleep somewhere and the star about to fall on one: in Types/Wonder.
export type WonderControlsController = ClientModule & WonderTypes.WonderControlsApi

-- What time of the night it is (spec 007, J1): its functions are in Types/Night.
export type NightControlsController = ClientModule & NightTypes.NightControlsApi

-- What the state says is worth celebrating, told once. Audio and Effects listen; neither works a
-- moment out by itself.
export type MomentsController = ClientModule & MomentsTypes.MomentsApi

-- Which panel is open: at most one at a time.
export type PanelControlsController = ClientModule & {
	read open: (name: PanelName) -> (),
	read close: () -> (),
	read current: () -> PanelName?,
	-- Fires with the panel that is open now, or nil when none is.
	read Changed: Signal<PanelName?>,
}

-- Draws the beasts and the coins of the pens near the camera.
export type PenViewController = ClientModule & WorldViews.Pens

-- Which beast of the pen follows the player and the request for another one (spec 007, M1). Each is named
-- by the key of Rules/CompanionRules.
export type CompanionControlsController = ClientModule & {
	-- The one that follows now, or nil without any.
	read current: () -> string?,
	-- The one that was asked for and waits for the server, or nil.
	read waiting: () -> string?,
	-- Asks the server to have a beast like `entry` follow.
	read choose: (entry: Economy.PenEntry) -> (),
	-- Fires when either of the two may be another one.
	read Changed: Signal<>,
}

-- Draws the beast that follows each player around (spec 007, M1).
export type CompanionViewController = ClientModule & {
	-- What a tap on the companion of the player with that UserId does, on this client alone.
	read pat: (userId: number) -> (),
}

-- Draws the treadmill of each plot, with its belt moving while somebody trains on it.
export type TreadmillViewController = ClientModule

-- Draws each cart over the server's body of it (decision D50), and each wild beast of Canyon.
export type CartViewController = ClientModule & WorldViews.CartShow
-- The voxel map (spec 003): what makes its pieces, draws the fixed ones, lights and moves it.
export type MapPieceViewController = ClientModule & WorldViews.MapPieces
export type LandmarkViewController = ClientModule
export type AmbienceViewController = ClientModule & WorldViews.Ambience
export type NightViewController = ClientModule & WorldViews.Detailed
export type SceneryViewController = ClientModule & WorldViews.Scenery
export type WildBeastViewController = ClientModule
-- Takes away, on this client alone, the gate of each biome the player has open.
export type GateViewController = ClientModule & WorldViews.Detailed

-- Dresses each biome over what the server lays in it: its field, its rocks, its mud and its potholes.
export type BiomeViewController = ClientModule

export type EffectsController = ClientModule & WorldViews.Detailed & {
	-- A burst of the color of a mutation at `at`, the bigger the rarer: for a capture or a first delivery.
	read burst: (mutation: string, at: CFrame) -> (),
}
export type AudioController = ClientModule & {
	-- Whether the sound effects and the music are heard from now on (decision D98).
	read setGroups: (sound: boolean, music: boolean) -> (),
}
-- Shows the tag of each player before their name in the chat.
export type ChatTagsController = ClientModule

-- What a mounted screen hands back: its root and the way to take it down.
export type ScreenHandle = {
	read instance: Instance,
	read destroy: () -> (),
}

-- The HUD stays on screen while the player plays; a panel opens over it.
export type ScreenLayer = "edge" | "hud" | "panel"

export type Screen = {
	read name: string,
	read layer: ScreenLayer,
	-- Builds the screen under `parent`, the root of its layer, with the pieces of UI/Primitives.
	read build: (parent: Instance, ctx: ClientContext) -> ScreenHandle,
}

export type AppInterface = ClientModule & {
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
	read TripControls: TripControlsController,
	read EconomyControls: EconomyControlsController,
	read ProgressControls: ProgressControlsController,
	read CartControls: CartControlsController,
	read BiomeControls: BiomeControlsController,
	read ShopControls: ShopControlsController,
	read CollectionControls: CollectionControlsController,
	read CompanionControls: CompanionControlsController,
	read SettingsControls: SettingsControlsController,
	read GoalControls: GoalControlsController,
	read WonderControls: WonderControlsController,
	read NightControls: NightControlsController,
	read PanelControls: PanelControlsController,
	read PenView: PenViewController,
	read CompanionView: CompanionViewController,
	read TreadmillView: TreadmillViewController,
	read Poses: ClientModule & PosesTypes.PosesApi,
	read CartView: CartViewController,
	read WildBeastView: WildBeastViewController,
	read GateView: GateViewController,
	read TutorialView: TutorialViewController,
	read Stands: ClientModule,
	read BiomeView: BiomeViewController,
	read MapPieceView: MapPieceViewController,
	read LandmarkView: LandmarkViewController,
	read AmbienceView: AmbienceViewController,
	read SceneryView: SceneryViewController,
	read NightView: NightViewController,
	read Moments: MomentsController,
	read Effects: EffectsController,
	read Audio: AudioController,
	read ChatTags: ChatTagsController,
	read App: AppInterface,
}

return {}
