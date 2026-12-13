--!strict
-- Main: the only LocalScript of the client. Lists every module in boot order and runs the lifecycle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
	-- The engine reads a player's input from the actions that hang from that Player.
	inputOwner = Players.LocalPlayer,
	-- The interface lives in the PlayerGui, which the engine creates with the player.
	guiRoot = Players.LocalPlayer:WaitForChild("PlayerGui"),
	frame = RunService.PreRender,
}

-- The context the modules are typed against, spelled out. The analyzer fails here when a field of
-- ClientContext has no module; Lifecycle fails at boot when MODULES does not build exactly this.
local expected: Context.ClientContext = {
	deps = deps,
	NetClient = NetClient,
	ClientState = ClientState,
	Input = Input,
	BeastView = BeastView,
	Carry = Carry,
	App = App,
}

Lifecycle.run(MODULES, deps, expected)
Log.info("Main", `client started with {#MODULES} modules`)
