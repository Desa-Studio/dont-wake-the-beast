--!strict
-- Main: the only LocalScript of the client. Lists every module in boot order and runs the lifecycle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Net = require(ReplicatedStorage.Shared.Infra.Net)
local Context = require(ReplicatedStorage.Shared.Types.Context)

local Controllers = script.Parent.Controllers
local BeastView = require(Controllers.BeastView)
local Carry = require(Controllers.Carry)
local Input = require(Controllers.Input)
local NetClient = require(Controllers.NetClient)
local ClientState = require(script.Parent.State.ClientState)
local App = require(script.Parent.UI.App)

-- Boot order. Every `init` runs before any `start`, each phase in this order: the interface goes
-- last because it reads what the controllers and ClientState set up.
local MODULES: { Lifecycle.Module } = {
	NetClient,
	ClientState,
	Input,
	BeastView,
	Carry,
	App,
}

-- What the controllers receive from outside; tests replace these with doubles. `Net.client`
-- waits here, before the lifecycle, for the remotes the server created.
local deps: Context.ClientDeps = {
	net = Net.client(),
}

Lifecycle.run(MODULES, deps)
Log.info("Main", `client started with {#MODULES} modules`)
