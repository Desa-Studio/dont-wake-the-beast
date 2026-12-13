--!strict
-- Main: the only Script of the server. Lists every module in boot order and runs the lifecycle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local PersistenceConfig = require(ReplicatedStorage.Shared.Config.Persistence)
local Validate = require(ReplicatedStorage.Shared.Config.Validate)
local HumanoidEvents = require(ReplicatedStorage.Shared.Infra.HumanoidEvents)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync)
local DevToolsRules = require(ReplicatedStorage.Shared.Rules.DevToolsRules)
local ProfileRules = require(ReplicatedStorage.Shared.Rules.ProfileRules)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)

local Services = script.Parent.Services
local Beasts = require(Services.Beasts)
local DevTools = require(Services.DevTools)
local Hazards = require(Services.Hazards)
local Movement = require(Services.Movement)
local NetRouter = require(Services.NetRouter)
local Persistence = require(Services.Persistence)
local PlayerInput = require(Services.PlayerInput)
local PlayerSession = require(Services.PlayerSession)
local Trip = require(Services.Trip)
local World = require(Services.World)

-- Broken config stops the boot here, naming each problem, before the profile store or any module
-- is built.
Validate.assert()

-- Boot order. Every `init` runs before any `start`, each phase in this order: PlayerSession goes
-- first because the others hang their per-player state from its sessions. Its `start` opens the
-- sessions of the players already here before the others listen, so a module that needs every
-- session uses `PlayerSession.observe`. PlayerStateSync lives in Infra and boots here: it owns
-- the loop that sends each player's state to that player's client.
local MODULES: { Lifecycle.Module } = {
	PlayerSession,
	PlayerInput,
	NetRouter,
	PlayerStateSync,
	Persistence,
	Movement,
	World,
	Hazards,
	Beasts,
	Trip,
	DevTools,
}

-- The seed of the server's randomness is drawn from 1 to this.
local SEED_MAX = 2 ^ 30

-- The store of saved profiles. Requiring ProfileStore already bound it to the close of the server,
-- where it ends every profile session it holds.
-- Reason: third-party module typed on its own terms; the services see it as Context.ProfileStore.
local newProfileStore: (name: string, template: unknown) -> Context.ProfileStore =
	ProfileStore.New :: any
local profileStore = newProfileStore(PersistenceConfig.StoreName, ProfileRules.template())

-- What the services receive from outside; tests replace these with the doubles of tests/fakes.
local deps: Context.ServerDeps = {
	players = Players,
	clock = os.clock,
	-- The clock every client shares with the server (decision D53).
	serverTime = function()
		return Workspace:GetServerTimeNow()
	end,
	seed = Random.new():NextInteger(1, SEED_MAX),
	frame = RunService.Heartbeat,
	net = Net.server(),
	humanoidEvents = HumanoidEvents,
	profileStore = profileStore,
	worldRoot = workspace,
	-- Server Authority reads input from the actions under each Player, made by the server (D61).
	inputOwnerOf = function(player: Player): Instance
		return player
	end,
	-- The trial stage and its shortcuts: in Studio and in the test universe, nowhere else.
	devTools = if DevToolsRules.isEnabled(game.GameId, RunService:IsStudio())
		then { stage = workspace }
		else nil,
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
	Movement = Movement,
	World = World,
	Hazards = Hazards,
	Beasts = Beasts,
	Trip = Trip,
	DevTools = DevTools,
}

Lifecycle.run(MODULES, deps, expected)
Log.info("Main", `server started with {#MODULES} modules`)
