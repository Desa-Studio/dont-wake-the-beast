--!strict
-- Main: the only LocalScript of the client. Lists every module in boot order and runs the lifecycle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local Log = require(ReplicatedStorage.Shared.Infra.Log)

local Controllers = script.Parent.Controllers
local BeastView = require(Controllers.BeastView)
local Carry = require(Controllers.Carry)
local Input = require(Controllers.Input)
local NetClient = require(Controllers.NetClient)
local App = require(script.Parent.UI.App)

-- Boot order. Every `init` runs before any `start`, each phase in this order: the interface goes
-- last because it reads what the controllers set up.
local MODULES: { Lifecycle.Module } = {
	NetClient,
	Input,
	BeastView,
	Carry,
	App,
}

Lifecycle.run(MODULES)
Log.info("Main", `client started with {#MODULES} modules`)
