--!strict
-- Main: the only Script of the server. Lists every module in boot order and runs the lifecycle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync)
local Context = require(ReplicatedStorage.Shared.Types.Context)

local Services = script.Parent.Services
local Beasts = require(Services.Beasts)
local Movement = require(Services.Movement)
local NetRouter = require(Services.NetRouter)
local Persistence = require(Services.Persistence)
local PlayerSession = require(Services.PlayerSession)
local Trip = require(Services.Trip)
local World = require(Services.World)

-- Boot order. Every `init` runs before any `start`, each phase in this order: PlayerSession goes
-- first because the others hang their per-player state from its sessions. PlayerStateSync lives
-- in Infra and boots here: it owns the loop that sends each player's state to that player's client.
local MODULES: { Lifecycle.Module } = {
	PlayerSession,
	NetRouter,
	PlayerStateSync,
	Persistence,
	Movement,
	World,
	Beasts,
	Trip,
}

-- What the services receive from outside; tests replace these with the doubles of tests/fakes.
local deps: Context.ServerDeps = {
	players = Players,
	clock = os.clock,
	net = Net.server(),
}

Lifecycle.run(MODULES, deps)
Log.info("Main", `server started with {#MODULES} modules`)
