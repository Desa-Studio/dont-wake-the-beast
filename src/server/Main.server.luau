--!strict
-- Main: the only Script of the server. Lists every module in boot order and runs the lifecycle.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

-- First of all, before any line that can throw: a boot that stops with no ProcessReceipt would let
-- Roblox acknowledge paid receipts by itself (decision D86). tools/arch checks that it stays here.
local ReceiptDesk = require(ReplicatedStorage.Shared.Infra.ReceiptDesk)
local receiptDesk = ReceiptDesk.open(MarketplaceService)

local CodesConfig = require(ReplicatedStorage.Shared.Config.Codes)
local LeaderboardConfig = require(ReplicatedStorage.Shared.Config.Leaderboard)
local PersistenceConfig = require(ReplicatedStorage.Shared.Config.Persistence)
local SwitchesConfig = require(ReplicatedStorage.Shared.Config.Switches)
local Validate = require(ReplicatedStorage.Shared.Config.Validate)
local AnalyticsSink = require(ReplicatedStorage.Shared.Infra.AnalyticsSink)
local BadgeDesk = require(ReplicatedStorage.Shared.Infra.BadgeDesk)
local ChatPrefix = require(ReplicatedStorage.Shared.Infra.ChatPrefix)
local HumanoidEvents = require(ReplicatedStorage.Shared.Infra.HumanoidEvents)
local Leaderstats = require(ReplicatedStorage.Shared.Infra.Leaderstats)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local LiveConfig = require(ReplicatedStorage.Shared.Infra.LiveConfig)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Marketplace = require(ReplicatedStorage.Shared.Infra.Marketplace)
local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local PlayerPresence = require(ReplicatedStorage.Shared.Infra.PlayerPresence)
local PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync)
local ScoreStore = require(ReplicatedStorage.Shared.Infra.ScoreStore)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)

local CrossCutting = script.Parent.CrossCutting
local Analytics = require(CrossCutting.Analytics)
local Goals = require(CrossCutting.Goals)
local HazardTips = require(CrossCutting.HazardTips)
local Leaderboard = require(CrossCutting.Leaderboard)
local Tutorial = require(CrossCutting.Tutorial)
local Services = script.Parent.Services
local Badges = require(Services.Badges)
local Beasts = require(Services.Beasts)
local Biomes = require(Services.Biomes)
local Carts = require(Services.Carts)
local Codes = require(Services.Codes)
local Collection = require(Services.Collection)
local Companions = require(Services.Companions)
local DevTools = require(Services.DevTools)
local Giant = require(Services.Giant)
local Guards = require(Services.Guards)
local Hazards = require(Services.Hazards)
local Invites = require(Services.Invites)
local Legendary = require(Services.Legendary)
local Movement = require(Services.Movement)
local NetRouter = require(Services.NetRouter)
local Pajamas = require(Services.Pajamas)
local Persistence = require(Services.Persistence)
local Night = require(Services.Night)
local PlayerInput = require(Services.PlayerInput)
local Peddler = require(Services.Peddler)
local Pen = require(Services.Pen)
local PlayerSession = require(Services.PlayerSession)
local Rebirth = require(Services.Rebirth)
local Settings = require(Services.Settings)
local Shop = require(Services.Shop)
local Switches = require(Services.Switches)
local Treadmill = require(Services.Treadmill)
local Trip = require(Services.Trip)
local Upgrades = require(Services.Upgrades)
local Vip = require(Services.Vip)
local Wallet = require(Services.Wallet)
local WildBeasts = require(Services.WildBeasts)
local Wonders = require(Services.Wonders)
local World = require(Services.World)

-- Broken config stops the boot here, naming each problem, before the profile store or any module
-- is built.
Validate.assert()

-- Boot order. Every `init` runs before any `start`, each phase in this order: PlayerSession goes
-- first because the others hang their per-player state from its sessions. Its `start` opens the
-- sessions of the players already here before the others listen, so a module that needs every
-- session uses `PlayerSession.observe`. PlayerStateSync lives in Infra and boots here: it owns
-- the loop that sends each player's state to that player's client. Tutorial, Goals,
-- HazardTips, Analytics and Leaderboard listen to the services, so they go after all of them.
local MODULES: { Lifecycle.Module } = {
	PlayerSession,
	PlayerInput,
	NetRouter,
	PlayerStateSync,
	Persistence,
	Switches,
	Wallet,
	Upgrades,
	Movement,
	World,
	Hazards,
	Night,
	Beasts,
	Pen,
	Trip,
	Treadmill,
	Rebirth,
	Biomes,
	Carts,
	Shop,
	Vip,
	Collection,
	Settings,
	Companions,
	Pajamas,
	WildBeasts,
	Guards,
	Legendary,
	Badges,
	Codes,
	Invites,
	Giant,
	Wonders,
	Peddler,
	Tutorial,
	Goals,
	HazardTips,
	Analytics,
	Leaderboard,
	DevTools,
}

-- The seed of the server's randomness is drawn from 1 to this.
local SEED_MAX = 2 ^ 30

-- The store of saved profiles. Nothing here binds the close of the server: requiring ProfileStore
-- already bound its own BindToClose, which in the published game ends every profile session it
-- holds with a last save (D41). In Studio that depends on Studio calling BindToClose when the
-- test stops, and without DataStore access the store only marks itself closing.
-- Reason: third-party module typed on its own terms; the services see it as Context.ProfileStore.
local newProfileStore: (name: string, template: unknown) -> Context.ProfileStore =
	ProfileStore.New :: any
local profileStore = newProfileStore(PersistenceConfig.StoreName, ProfileRules.template())
-- The signals where the store reports its own failures; Persistence logs them.
-- Reason: third-party signals typed on their own terms; Persistence sees them as these.
local profileStoreEvents: Context.ProfileStoreEvents = {
	OnError = ProfileStore.OnError :: any,
	OnOverwrite = ProfileStore.OnOverwrite :: any,
	OnCriticalToggle = ProfileStore.OnCriticalToggle :: any,
}

local liveMarketplace = Marketplace.live(receiptDesk)
-- Runs what a trial purchase does later.
local function delay(seconds: number, fn: () -> ())
	task.delay(seconds, fn)
end
-- Trial purchases of what has no id yet (decision D93), where the shortcuts of `devTools` exist and
-- nowhere else: the simulator throws in any other server. tools/arch checks this condition.
local trialMarketplace = if DevToolsRules.isEnabled(game.GameId, RunService:IsStudio())
	then MarketplaceSim.new(liveMarketplace, delay)
	else nil

-- What the services receive from outside; tests replace these with the doubles of tests/fakes.
local deps: Context.ServerDeps = {
	players = Players,
	clock = os.clock,
	-- The clock every client shares with the server (decision D53).
	serverTime = function()
		return Workspace:GetServerTimeNow()
	end,
	-- Seconds since the Unix epoch in UTC: when a pen was last settled is saved on it (D63).
	wallTime = function()
		return os.time()
	end,
	seed = Random.new():NextInteger(1, SEED_MAX),
	frame = RunService.Heartbeat,
	net = Net.server(),
	humanoidEvents = HumanoidEvents,
	profileStore = profileStore,
	profileStoreEvents = profileStoreEvents,
	worldRoot = workspace,
	-- Server Authority reads input from the actions under each Player, made by the server (D61).
	inputOwnerOf = function(player: Player): Instance
		return player
	end,
	-- The trial stage and its shortcuts: in Studio and in the test universe, nowhere else.
	devTools = if DevToolsRules.isEnabled(game.GameId, RunService:IsStudio())
		then { stage = workspace, purchases = trialMarketplace }
		else nil,
	marketplace = trialMarketplace or liveMarketplace,
	-- Studio sends no analytics: there they go to the log.
	analytics = if RunService:IsStudio() then AnalyticsSink.studio() else AnalyticsSink.live(),
	whenConnected = PlayerPresence.whenConnected,
	-- An attribute of the Player reaches every client, whose ChatTags reads it.
	setChatTag = function(player: Player, tag: string?)
		player:SetAttribute(ChatPrefix.TAG_ATTRIBUTE, tag)
	end,
	showStats = Leaderstats.show,
	-- Studio keeps none: with access to the API it would write there the Speed its shortcuts give.
	bestSpeeds = if RunService:IsStudio()
		then nil
		else ScoreStore.live(LeaderboardConfig.StoreName),
	badges = BadgeDesk.live(),
	giftCodes = LiveConfig.source(CodesConfig.ConfigKey),
	switches = LiveConfig.sourceOfAll({
		SwitchesConfig.Keys.Mother,
		SwitchesConfig.Keys.MotherPercent,
		SwitchesConfig.Keys.Sam,
		SwitchesConfig.Keys.Bed,
		SwitchesConfig.Keys.GoldenHour,
	}),
	referrerOf = function(player: Player): unknown
		-- Reason: the field is newer than the types of the analyzer.
		return (player:GetJoinData() :: any).ReferredByPlayerId
	end,
}

-- The context the modules are typed against, spelled out. The analyzer fails here when a field of
-- ServerContext has no module; Lifecycle fails at boot when MODULES does not build exactly this.
local expected: Context.ServerContext = {
	deps = deps,
	PlayerSession = PlayerSession,
	PlayerInput = PlayerInput,
	NetRouter = NetRouter,
	PlayerStateSync = PlayerStateSync,
	Persistence = Persistence,
	Switches = Switches,
	Wallet = Wallet,
	Upgrades = Upgrades,
	Movement = Movement,
	World = World,
	Hazards = Hazards,
	Night = Night,
	Beasts = Beasts,
	Pen = Pen,
	Trip = Trip,
	Treadmill = Treadmill,
	Rebirth = Rebirth,
	Biomes = Biomes,
	Carts = Carts,
	Shop = Shop,
	Vip = Vip,
	Collection = Collection,
	Settings = Settings,
	Companions = Companions,
	Pajamas = Pajamas,
	WildBeasts = WildBeasts,
	Guards = Guards,
	Legendary = Legendary,
	Badges = Badges,
	Codes = Codes,
	Invites = Invites,
	Giant = Giant,
	Wonders = Wonders,
	Peddler = Peddler,
	Tutorial = Tutorial,
	Goals = Goals,
	HazardTips = HazardTips,
	Analytics = Analytics,
	Leaderboard = Leaderboard,
	DevTools = DevTools,
}

Lifecycle.run(MODULES, deps, expected)
Log.info("Main", `server started with {#MODULES} modules`)
