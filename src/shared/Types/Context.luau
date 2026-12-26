--!strict
-- Context: what a server module sees of its peers through `ctx`. The client's half is in
-- ClientContext; the session is in Session, the server's dependencies in Deps, the wire in Wire
-- and the profile store in ProfileStore. This layer cannot require the modules it describes, so
-- each service has its interface type here and checks itself against it where it returns.
local Badge = require(script.Parent.Badge)
local Beast = require(script.Parent.Beast)
local BiomeTypes = require(script.Parent.Biome)
local CartTypes = require(script.Parent.Cart)
local CollectionTypes = require(script.Parent.Collection)
local Deps = require(script.Parent.Deps)
local Economy = require(script.Parent.Economy)
local GiantTypes = require(script.Parent.Giant)
local GoalTypes = require(script.Parent.Goal)
local NightTypes = require(script.Parent.Night)
local Packages = require(script.Parent.Packages)
local Peddler = require(script.Parent.Peddler)
local Profile = require(script.Parent.Profile)
local ProfileStoreTypes = require(script.Parent.ProfileStore)
local Result = require(script.Parent.Result)
local SessionTypes = require(script.Parent.Session)
local SettingsTypes = require(script.Parent.Settings)
local ShopTypes = require(script.Parent.Shop)
local Switches = require(script.Parent.Switches)
local TripTypes = require(script.Parent.Trip)
local TutorialTypes = require(script.Parent.Tutorial)
local Wire = require(script.Parent.Wire)
local WonderTypes = require(script.Parent.Wonder)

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

-- The lifecycle every server module has. Each service below is `ServerModule & { ... }` with its
-- own fields only.
export type ServerModule = {
	read name: string,
	read init: (ctx: ServerContext) -> (),
	read start: () -> (),
}

export type PlayerSessionService = ServerModule & {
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

export type NetRouterService = ServerModule & {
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
export type PlayerStateSync = ServerModule & {
	-- Throws on a key that is not in Infra/StateKeys.
	read set: (session: Session, key: string, value: unknown) -> (),
	read snapshot: (session: Session) -> (),
	read flush: (now: number) -> (),
}

export type PersistenceService = ServerModule & {
	-- Starts a save of the session's profile now, without waiting for it. Returns false, and
	-- saves nothing, when the session has no profile loaded or its profile session has ended. True
	-- does not mean saved: one that fails is made again after the gap of saveSoon, and whoever has to
	-- know that the store kept the data asks saveConfirmed.
	read saveNow: (session: Session) -> boolean,
	-- Saves the session's profile soon: now, or once the gap since its last save has passed
	-- (decision D75). Returns false, as saveNow does, when there is nothing to save.
	read saveSoon: (session: Session) -> boolean,
	-- Yields. Saves, and returns true once the store says it saved data that `isSaved` accepts;
	-- false when it did not in ConfirmAttempts times ConfirmSeconds, or the session had no profile
	-- open when it was called. A player who leaves meanwhile does not end the wait: the last save of
	-- the session counts too (decision D86).
	-- Reason: `saved` is what the store holds, of any shape.
	read saveConfirmed: (session: Session, isSaved: (saved: any) -> boolean) -> boolean,
	-- Leaves a message of `kind` on the profile of the player with `userId`, who may be in another server
	-- or in none. Does not wait for it.
	read sendMail: (userId: number, kind: string) -> (),
	-- Has `reader` take each message of `kind`, once its player is ready: it must not yield, and what it
	-- changes in the profile is saved with the message gone. False leaves it for another time. One reader
	-- per kind, registered in `start`.
	read readMail: (kind: string, reader: (session: Session) -> boolean) -> (),
}

export type DevToolsService = ServerModule & {
	-- Delivers a beast of the trial species to the player's pen and returns how many it holds. Fails
	-- with "disabled" where the server has no development shortcuts, with "not_ready" when the player
	-- has no loaded profile and, when Trip does not take the beast, as deliverBiome does.
	read addBeast: (player: Player) -> Result.Result<number>,
	-- Adds 10,000 coins to the coins on the player's pen and returns how many it holds now
	-- (conflict C14). Fails as addBeast does.
	read addCoins: (player: Player) -> Result.Result<number>,
	-- Adds Speed to the player's profile and returns the Speed it holds now. Fails as addBeast does.
	read addSpeed: (player: Player) -> Result.Result<number>,
	-- Grants a rebirth through Rebirth.grant and returns the rebirths the profile holds now.
	read addRebirth: (player: Player) -> Result.Result<number>,
	-- Opens every biome of Config/Biomes without charging and returns how many it opened.
	read openBiomes: (player: Player) -> Result.Result<number>,
	-- Spawns a Legendary now and returns its id; fails with "none" when none can spawn.
	read spawnLegendary: (player: Player) -> Result.Result<string>,
	-- Delivers to the player one beast of each species that the reward of a biome asks for and returns
	-- how many: the biome they stand in or, outside every biome, the first open one that their
	-- collection does not complete, or Meadow. Stops at the first one that Trip does not take
	-- and fails with why: "no_character", "carrying", "pen_full", "locked" or "refused".
	read deliverBiome: (player: Player) -> Result.Result<number>,
	-- Puts a mutated beast to sleep in the biome the player stands in, or in Swamp, and returns its id.
	read spawnWonder: (player: Player) -> Result.Result<string>,
	-- Calls a star now; fails with "none" when it cannot.
	read callStar: (player: Player) -> Result.Result<boolean>,
	-- Moves the clock of the night to a little before the next one of a kind, a normal one first and then
	-- the others in turns, and returns which.
	read nextNight: (player: Player) -> Result.Result<NightTypes.Trial>,
	-- Changes what the next trial purchase does and returns the new mode (decision D93). Fails with
	-- "disabled" where the server has no trial purchases.
	read nextPurchase: (player: Player) -> Result.Result<string>,
}

export type MovementService = ServerModule & {
	-- Where the character of the session is, or nil while the player has no character.
	read positionOf: (session: Session) -> Vector3?,
	-- Whether the player walked there: false from a jump no walk explains until the watch puts them
	-- back, and without a character. Nothing a place gives to a cargo counts meanwhile (D125).
	read hasWalked: (session: Session) -> boolean,
	-- The studs per second the player walks at now by the rules, whether they move or not.
	read walkSpeedOf: (session: Session) -> number,
	-- The direction on the ground its character faces, of length 1, or nil without a character.
	read facingOf: (session: Session) -> Vector3?,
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
	-- Fires after `teleport` moved the character of the session.
	read Teleported: Signal<Session>,
}
export type WorldService = ServerModule & {
	-- The plot of the session, from 1 to Config/World.PlotCount, or nil when the row was full.
	read plotOf: (session: Session) -> number?,
	-- Whether a position is inside the delivery zone of the session's own plot.
	read isInDeliveryZone: (session: Session, position: Vector3) -> boolean,
	-- Whether a position is on the collect plate of the session's own plot (decision D62).
	read isOnCollectPlate: (session: Session, position: Vector3) -> boolean,
	-- Whether a position is inside the plot of the session, PlotWidth by PlotDepth.
	read isInOwnPlot: (session: Session, position: Vector3) -> boolean,
}
export type HazardsService = ServerModule & {
	-- Fires when a player carrying a beast runs into a hazard, as the server sees them.
	read Bumped: Signal<Session, TripTypes.Hazard>,
	-- Fires when a player carrying a beast walks into a pool of mud, which only slows them.
	read Waded: Signal<Session>,
	-- Whether the player stands in mud (decision D80).
	read inMud: (session: Session) -> boolean,
	-- A hazard another module saw, such as a wild beast's ram: fires Bumped while the player
	-- carries, as the hazards Hazards sees itself.
	read bump: (session: Session, kind: TripTypes.Hazard) -> (),
}
export type BeastsService = ServerModule & {
	-- Makes a sleeping beast, with the mutation and the size it is given, and returns its id. It rolls
	-- neither itself (decisions D67 and D96). Throws for a species the game does not have.
	read spawn: (
		speciesId: string,
		position: Vector3,
		mutation: Beast.Mutation?,
		size: Beast.Size?
	) -> string,
	-- Makes a sleeping beast of a normal size, with a mutation if it is given one, on the ground at `position` for the new player
	-- `userId`, and returns its id. Nobody else sees it but in their arms, wakes it or takes it.
	read layFor: (id: number, species: string, at: Vector3, form: Beast.LaidForm?) -> string,
	-- Gives a sleeping beast without one a mutation, or takes its own away with nil; false, and no change, for any other.
	read mutate: (beastId: string, mutation: Beast.Mutation?) -> boolean,
	-- Fires with a copy of the record of a beast that has just come to sleep in the world.
	read Born: Signal<Beast.Record>,
	-- Fires with the id of a beast that does not sleep in the world any more: captured or vanished.
	read SleepEnded: Signal<string>,
	-- Fires when a sleeping beast that did not know about a player hears them sprint.
	read Heard: Signal<Session>,
	-- A copy of the beast's record, or nil for an id no beast has.
	read get: (beastId: string) -> Beast.Record?,
	read all: () -> { Beast.Record },
	-- Moves the beast along an event if Rules/BeastFsm allows it; false, and no change, if not.
	read apply: (beastId: string, event: Beast.Event) -> boolean,
	-- Puts a beast down on the ground at a position, facing a direction on the ground if given.
	read moveTo: (beastId: string, position: Vector3, facing: Vector3?) -> (),
	-- Names the player who carries a Carried beast, for every client to draw it in their arms.
	-- Leaving the Carried state clears it.
	read setCarrier: (beastId: string, userId: number?) -> (),
	-- Lets a carried beast go at `position`: Loose, lost by `lostBy`, awake and running if it has
	-- a `flight` and asleep without one. false, and no change, when it cannot.
	read release: (
		beastId: string,
		position: Vector3,
		lostBy: number?,
		flight: Beast.Flight?
	) -> boolean,
	-- Notes what the bar of a loose beast that lies asleep will hold when somebody takes it up.
	read keepSleep: (beastId: string, sleep: number) -> (),
	-- Until when, on the server's clock, the player with `userId` has noticed the beast; nil when
	-- they have not.
	read noticedUntil: (beastId: string, userId: number) -> number?,
	-- Shows the mood of a carried beast on its model, for every client to draw it.
	read setMood: (beastId: string, mood: TripTypes.Mood) -> (),
	-- Shows the slot of the cart a carried beast rides in, or none with nil. Leaving Carried clears it.
	read setSlot: (beastId: string, slot: number?) -> (),
}

-- What the team may turn off with the game running (spec 011, AD): its functions are in Types/Switches.
export type SwitchesService = ServerModule & Switches.SwitchesApi

-- The night that falls on every server at once (spec 007, J1). Every other module asks it, and not
-- NightRules, what time of the night it is: a trial may have moved its clock.
export type NightService = ServerModule & {
	-- Seconds of the clock of the night, for NightRules: the one the clients share plus the shift of a trial.
	read now: () -> number,
	-- Whether it is night: no beast wakes up by itself.
	read isAsleep: () -> boolean,
	-- What the chance of each mutation of a beast born now is multiplied by; whether it is the Golden Hour.
	read mutationFactor: () -> number,
	read isHour: () -> boolean,
	-- Moves the clock of the night ahead, for every client too, to a little before the next night of
	-- that kind. Only DevTools calls it.
	read jump: (kind: NightTypes.Trial) -> (),
	-- Fires when a night falls, with its number, and when it ends and the new beasts come.
	read Fell: Signal<number>,
	read Dawned: Signal<number>,
}

-- The trip of each player on foot: its functions are in Types/Trip.
export type TripService = ServerModule & TripTypes.TripApi<Session>

-- The coins, the upgrades and the pen: their functions are in Types/Economy.
export type WalletService = ServerModule & Economy.WalletApi<Session>
export type UpgradesService = ServerModule & Economy.UpgradesApi<Session>
export type PenService = ServerModule & Economy.PenApi<Session>

-- The treadmill of each player: the Speed it trains, the treadmill level and who is training on it
-- (decision D71). Owns `profile.speed` and `profile.drinkUntil`.
export type TreadmillService = ServerModule & {
	-- The Speed the profile holds, 0 while the profile is not loaded.
	read speedOf: (session: Session) -> number,
	-- The treadmill level, which is the number of rebirths (D10); 0 while the profile is not loaded.
	read levelOf: (session: Session) -> number,
	read isTraining: (session: Session) -> boolean,
	-- Sets the Speed to 0, as a rebirth does.
	read resetSpeed: (session: Session) -> (),
	-- Adds `amount` Speed. Throws on an amount that is not a finite number above 0.
	read addSpeed: (session: Session, amount: number) -> (),
	-- Gives an Energy Drink, as one bought but without a price.
	read giveDrink: (session: Session) -> (),
	-- Fires when the player gets on the treadmill (true) or off it (false).
	read TrainingChanged: Signal<Session, boolean>,
	-- Fires with each bubble a player who trains popped.
	read BubblePopped: Signal<Session>,
}

-- The rebirths of each player (decision D73). Owns `profile.rebirths`.
export type RebirthService = ServerModule & {
	-- The rebirths the profile holds, 0 while the profile is not loaded.
	read rebirthsOf: (session: Session) -> number,
	-- How many carts the rebirths done give (decision D74).
	read cartsOf: (session: Session) -> number,
	-- Grants one more rebirth, up to the last, without charging or resetting anything (DevTools).
	read grant: (session: Session) -> (),
	-- Fires after a rebirth with the number of rebirths the player has now.
	read Rebirthed: Signal<Session, number>,
}

-- The services of sprint 5: their functions are in Types/Cart and Types/Biome.
export type BiomesService = ServerModule & BiomeTypes.BiomesApi
export type CartsService = ServerModule & CartTypes.CartsApi
export type WildBeastsService = ServerModule
-- The mother that runs after who takes a Rare or better (spec 009, L). Off unless Config/Guards says so.
export type GuardsService = ServerModule & TripTypes.GuardsApi<Session>
export type LegendaryService = ServerModule & BiomeTypes.LegendaryApi
export type GiantService = ServerModule & GiantTypes.GiantApi<Session>
-- The rare beasts everybody is told of and the star that falls on one: in Types/Wonder.
export type WondersService = ServerModule & WonderTypes.WondersApi
-- What the night peddler sells (spec 009, K). Owns `profile.peddler`.
export type PeddlerService = ServerModule & Peddler.PeddlerApi<Session>

-- The modules of sprint 6: their functions are in Types/Shop and Types/Tutorial. Tutorial, Analytics
-- and Leaderboard live in CrossCutting: they listen to the services, and no service reads them.
export type ShopService = ServerModule & ShopTypes.ShopApi<Session>
export type VipService = ServerModule
-- The services of sprint 7: what Collection offers is in Types/Collection.
export type CollectionService = ServerModule & CollectionTypes.CollectionApi<Session>
export type SettingsService = ServerModule & SettingsTypes.SettingsApi<Session>
-- Answers RedeemCode with what a gift code gives (spec 007); no module reads it.
export type CodesService = ServerModule
-- Pays who brings a friend, and the friend (spec 007); no module reads it.
export type InvitesService = ServerModule
-- Gives the badges of Roblox (spec 007): what it offers is in Types/Badge.
export type BadgesService = ServerModule & Badge.BadgesApi<Session>
-- Tell every client which beast follows each player (spec 007, M1) and who wears the pajamas (spec 012, AL); no module reads them.
export type CompanionsService = ServerModule
export type PajamasService = ServerModule
export type TutorialService = ServerModule & TutorialTypes.TutorialApi<Session>
-- Pays the goals after the tutorial (spec 006): its client asks through ClaimGoal. Only Analytics listens to it.
export type GoalsService = ServerModule & GoalTypes.GoalsApi<Session>
-- Tells each player of a pothole, a pool of mud and a rock once (spec 011, AH); no module reads it.
export type HazardTipsService = ServerModule
export type AnalyticsService = ServerModule
export type LeaderboardService = ServerModule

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
	read Switches: SwitchesService,
	read Wallet: WalletService,
	read Upgrades: UpgradesService,
	read Movement: MovementService,
	read World: WorldService,
	read Hazards: HazardsService,
	read Night: NightService,
	read Beasts: BeastsService,
	read Pen: PenService,
	read Trip: TripService,
	read Treadmill: TreadmillService,
	read Rebirth: RebirthService,
	read Biomes: BiomesService,
	read Carts: CartsService,
	read Shop: ShopService,
	read Vip: VipService,
	read Collection: CollectionService,
	read Settings: SettingsService,
	read Companions: CompanionsService,
	read Pajamas: PajamasService,
	read WildBeasts: WildBeastsService,
	read Guards: GuardsService,
	read Legendary: LegendaryService,
	read Badges: BadgesService,
	read Codes: CodesService,
	read Invites: InvitesService,
	read Giant: GiantService,
	read Wonders: WondersService,
	read Peddler: PeddlerService,
	read Tutorial: TutorialService,
	read Goals: GoalsService,
	read HazardTips: HazardTipsService,
	read Analytics: AnalyticsService,
	read Leaderboard: LeaderboardService,
	read DevTools: DevToolsService,
}

return {}
