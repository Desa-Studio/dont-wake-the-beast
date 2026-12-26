--!strict
-- ClientContext: what a client module sees of its peers through `ctx`. Each controller, the
-- client state and App check themselves against their interface type here where they return.
local BeastViewTypes = require(script.Parent.BeastView)
local BiomeTypes = require(script.Parent.Biome)
local CarryTypes = require(script.Parent.Carry)
local CartTypes = require(script.Parent.Cart)
local ChatTypes = require(script.Parent.ChatWindow)
local CollectionTypes = require(script.Parent.Collection)
local CompanionTypes = require(script.Parent.Companion)
local Context = require(script.Parent.Context)
local Creature = require(script.Parent.Creature)
local Economy = require(script.Parent.Economy)
local GiantTypes = require(script.Parent.Giant)
local GoalTypes = require(script.Parent.Goal)
local InputTypes = require(script.Parent.Input)
local InviteTypes = require(script.Parent.Invite)
local MapPiece = require(script.Parent.MapPiece)
local MomentsTypes = require(script.Parent.Moments)
local NetClientTypes = require(script.Parent.NetClient)
local NightTypes = require(script.Parent.Night)
local Packages = require(script.Parent.Packages)
local PeddlerTypes = require(script.Parent.Peddler)
local PosesTypes = require(script.Parent.Poses)
local Progress = require(script.Parent.Progress)
local SettingsTypes = require(script.Parent.Settings)
local ShopTypes = require(script.Parent.Shop)
local TreadmillModel = require(script.Parent.TreadmillModel)
local TripTypes = require(script.Parent.Trip)
local TutorialTypes = require(script.Parent.Tutorial)
local WonderTypes = require(script.Parent.Wonder)
local WeatherTypes = require(script.Parent.Weather)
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
	-- The same point as the camera has it: X to its right, Y up and Z behind it; nil while there is none.
	read toCamera: ((point: Vector3) -> Vector3?)?,
	read film: ((at: CFrame?) -> boolean)?, -- The camera there, or back. False: less motion.
	-- Has the frames from now on be seen that share of the way to `at`, while the player keeps their feet and
	-- their camera; nil stops it.
	read glance: ((at: CFrame?, share: number) -> ())?,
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
	-- Where the eyes of those creatures are, by species: Config/Faces in the game.
	read faces: { [string]: Creature.Face }?,
	-- Makes the part of a mesh; it yields. `AssetService:CreateMeshPartAsync` in the game, a
	-- plain part in a test.
	read createMeshPart: ((meshId: string) -> BasePart)?,
	-- Waits until the mesh `part` wears can be seen and says whether it came; it yields unless it is there.
	read bringMesh: ((part: BasePart) -> boolean)?,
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
	-- The prompt of a product closed on this client: whose, which id and whether Roblox says it was bought.
	read productClosed: (
		RBXScriptSignal<number, number, boolean> | Signal<number, number, boolean>
	)?,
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
	-- The keyboard on the screen of a phone: where its top is now, or nil once it is gone.
	read onScreenKeyboard: ((listener: (top: number?) -> ()) -> () -> ())?,
	-- Whether the engine is playing again the last steps, which the server corrected.
	read isResimulating: (() -> boolean)?,
	-- How a key or a button is called, and its picture.
	read keyText: ((key: Enum.KeyCode) -> string)?,
	read keyImage: ((key: Enum.KeyCode) -> string)?,
	-- Moves the focus of the gamepad to `object`, or lets it go with nil; and where it is.
	read select: ((object: GuiObject?) -> ())?,
	read selected: (() -> GuiObject?)?,
	-- Roblox's window to invite friends. Without it nobody may invite.
	read invitePrompt: InviteTypes.Prompt?,
}

-- The lifecycle every client module has. Each controller below is `ClientModule & { ... }` with
-- its own fields only, the same way as ServerModule.
export type ClientModule = {
	read name: string,
	read init: (ctx: ClientContext) -> (),
	read start: () -> (),
}

-- The client's end of the network: its functions are in Types/NetClient.
export type NetClientController = ClientModule & NetClientTypes.NetClientApi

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

-- What draws the beasts: its functions and what they give are in Types/BeastView.
export type NearBeast = BeastViewTypes.NearBeast
export type Box = BeastViewTypes.Box
export type CarriedBeast = BeastViewTypes.CarriedBeast
export type DrawingSpec = BeastViewTypes.DrawingSpec
export type BeastViewController = ClientModule & BeastViewTypes.BeastViewApi

-- What takes a beast in the arms: its functions are in Types/Carry.
export type CarryController = ClientModule & CarryTypes.CarryApi

-- What the trip HUD reads and asks for: the cargo, the Calm, Sprint and whom to help.
export type TripControlsController = ClientModule & {
	read cargo: () -> { TripTypes.TripBeast },
	read calmCharges: () -> number,
	-- Seconds until the next help to another player that takes no charge, 0 when it is now; and whether the
	-- local player can help somebody now, with that one or with a charge.
	read freeHelpIn: () -> number,
	read canHelp: () -> boolean,
	-- Whether a press for a Calm asks for nothing, for a moment after one that ended well.
	read isTooSoon: () -> boolean,
	-- The Calm in progress, or nil when there is none.
	read calm: () -> TripTypes.CalmView?,
	read sprinting: () -> boolean,
	-- The UserId of the player a Calm would help, or nil when it would calm the local player.
	read helpTarget: () -> number?,
	-- Who calms the beast of the local player, or nil when no other player does.
	read helper: () -> TripTypes.HelperView?,
	-- What the Calm action does: asks the server for a Calm, for the help target if there is one.
	read beginCalm: () -> (),
	read CargoChanged: Signal<{ TripTypes.TripBeast }>,
	read CalmChanged: Signal<TripTypes.CalmView?>,
	read CalmChargesChanged: Signal<number>,
	read SprintChanged: Signal<boolean>,
	read HelpTargetChanged: Signal<number?>,
	read HelperChanged: Signal<TripTypes.HelperView?>,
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
export type GoalControlsController = ClientModule & GoalTypes.GoalControlsApi & {
	-- Where what the line asks for is done; nil for what cannot be done yet, or while its coins wait there.
	read sends: () -> TutorialTypes.Sending?,
}

-- The rare beasts that sleep somewhere and the star about to fall on one: in Types/Wonder.
export type WonderControlsController = ClientModule & WonderTypes.WonderControlsApi

-- What time of the night it is (spec 007, J1): its functions are in Types/Night.
export type NightControlsController = ClientModule & NightTypes.NightControlsApi
-- Where the night peddler is and what he sells (spec 009, K): its functions are in Types/Peddler.
export type PeddlerControlsController = ClientModule & PeddlerTypes.PeddlerControlsApi
export type GiantControlsController = ClientModule & GiantTypes.GiantControlsApi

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

-- What is on each plot: its beasts and coins, the look of its owner's rebirths and its treadmill.
export type PenViewController = ClientModule & WorldViews.Pens
export type PlotViewController = ClientModule & WorldViews.Plots
export type BedViewController = ClientModule & WorldViews.Beds
export type TreadmillViewController = ClientModule

-- The beast that follows each player, and the choice of which one.
export type CompanionControlsController = ClientModule & CompanionTypes.CompanionControlsApi
export type CompanionViewController = ClientModule & CompanionTypes.CompanionViewApi
-- Dresses who wears the pajamas of the first rebirth (spec 012, AL); no module reads it.
export type PajamasViewController = ClientModule

-- Draws each cart over the server's body of it (decision D50), and each wild beast of Canyon.
export type CartViewController = ClientModule & WorldViews.CartShow
-- The voxel map (spec 003): what makes its pieces, draws the fixed ones, lights and moves it.
export type MapPieceViewController = ClientModule & WorldViews.MapPieces
export type LandmarkViewController = ClientModule
export type AmbienceViewController = ClientModule & WorldViews.Ambience
export type NightViewController = ClientModule & WorldViews.Detailed
export type WeatherViewController = ClientModule & WeatherTypes.WeatherViewApi
export type GiantViewController = ClientModule & WorldViews.Detailed
export type SceneryViewController = ClientModule & WorldViews.Scenery
export type WildBeastViewController = ClientModule
-- Draws the mother that runs after who took her beast (spec 009, L).
export type GuardViewController = ClientModule & WorldViews.Detailed & {
	-- How close the one after the local player is, from 0, far or none, to 1, on their heels.
	read behind: () -> number,
	-- Fires with each step of that one and how close she is.
	read Stepped: Signal<number>,
}
-- Takes away, on this client alone, the gate of each biome the player has open.
export type GateViewController = ClientModule & WorldViews.Detailed

-- Dresses each biome over what the server lays in it: its field, its rocks, its mud and its potholes.
export type BiomeViewController = ClientModule

export type EffectsController = ClientModule & WorldViews.EffectsApi
export type AudioController = ClientModule & WorldViews.Groups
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
	read PeddlerControls: PeddlerControlsController,
	read GiantControls: GiantControlsController,
	read PanelControls: PanelControlsController,
	read PenView: PenViewController,
	read CompanionView: CompanionViewController,
	read PajamasView: PajamasViewController,
	read PlotView: PlotViewController,
	read BedView: BedViewController,
	read TreadmillView: TreadmillViewController,
	read Poses: ClientModule & PosesTypes.PosesApi,
	read CartView: CartViewController,
	read WildBeastView: WildBeastViewController,
	read NoiseView: ClientModule,
	read GuardView: GuardViewController,
	read GateView: GateViewController,
	read TutorialView: TutorialViewController,
	read Stands: ClientModule,
	read PeddlerView: ClientModule,
	read BiomeView: BiomeViewController,
	read MapPieceView: MapPieceViewController,
	read LandmarkView: LandmarkViewController,
	read AmbienceView: AmbienceViewController,
	read SceneryView: SceneryViewController,
	read NightView: NightViewController,
	read WeatherView: WeatherViewController,
	read GiantView: GiantViewController,
	read Moments: MomentsController,
	read GiftControls: ClientModule & InviteTypes.GiftControlsApi,
	read Effects: EffectsController,
	read Audio: AudioController,
	read ChatTags: ChatTagsController,
	read App: AppInterface,
}

return {}
