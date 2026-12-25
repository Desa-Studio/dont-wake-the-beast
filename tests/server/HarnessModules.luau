--!strict
-- HarnessModules: the server modules ServerHarness boots, in the order of Main, and where each
-- one is found. A task that adds a service adds it to both lists.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)

local HarnessModules = {}

-- The boot order of Main, without DevTools, which only Studio boots.
HarnessModules.BOOT_ORDER = table.freeze({
	"PlayerSession",
	"PlayerInput",
	"NetRouter",
	"PlayerStateSync",
	"Persistence",
	"Switches",
	"Wallet",
	"Upgrades",
	"Movement",
	"World",
	"Hazards",
	"Night",
	"Beasts",
	"Pen",
	"Trip",
	"Treadmill",
	"Rebirth",
	"Biomes",
	"Carts",
	"Shop",
	"Vip",
	"Collection",
	"Settings",
	"Companions",
	"Pajamas",
	"WildBeasts",
	"Guards",
	"Legendary",
	"Badges",
	"Codes",
	"Invites",
	"Giant",
	"Wonders",
	"Peddler",
	"Tutorial",
	"Goals",
	"HazardTips",
	"Analytics",
	"Leaderboard",
})

-- Every module of Main in its boot order, DevTools last: what a server with the development
-- shortcuts boots. A new list on every call.
function HarnessModules.withDevTools(): { string | Lifecycle.Module }
	local modules: { string | Lifecycle.Module } = {}
	for _, name in HarnessModules.BOOT_ORDER do
		table.insert(modules, name)
	end
	table.insert(modules, "DevTools")
	return modules
end

-- The modules a harness can boot, by name. Built on each call, after the spec reset the modules,
-- so that every boot gets fresh copies.
function HarnessModules.catalog(): { [string]: Lifecycle.Module }
	local CrossCutting = ServerScriptService.Server.CrossCutting
	local Services = ServerScriptService.Server.Services
	return {
		PlayerSession = require(Services.PlayerSession),
		PlayerInput = require(Services.PlayerInput),
		NetRouter = require(Services.NetRouter),
		PlayerStateSync = require(ReplicatedStorage.Shared.Infra.PlayerStateSync),
		Persistence = require(Services.Persistence),
		Switches = require(Services.Switches),
		Wallet = require(Services.Wallet),
		Upgrades = require(Services.Upgrades),
		Movement = require(Services.Movement),
		World = require(Services.World),
		Hazards = require(Services.Hazards),
		Night = require(Services.Night),
		Beasts = require(Services.Beasts),
		Pen = require(Services.Pen),
		Trip = require(Services.Trip),
		Treadmill = require(Services.Treadmill),
		Rebirth = require(Services.Rebirth),
		Biomes = require(Services.Biomes),
		Carts = require(Services.Carts),
		Shop = require(Services.Shop),
		Vip = require(Services.Vip),
		Collection = require(Services.Collection),
		Settings = require(Services.Settings),
		Companions = require(Services.Companions),
		Pajamas = require(Services.Pajamas),
		WildBeasts = require(Services.WildBeasts),
		Guards = require(Services.Guards),
		Legendary = require(Services.Legendary),
		Badges = require(Services.Badges),
		Codes = require(Services.Codes),
		Invites = require(Services.Invites),
		Giant = require(Services.Giant),
		Wonders = require(Services.Wonders),
		Peddler = require(Services.Peddler),
		Tutorial = require(CrossCutting.Tutorial),
		Goals = require(CrossCutting.Goals),
		HazardTips = require(CrossCutting.HazardTips),
		Analytics = require(CrossCutting.Analytics),
		Leaderboard = require(CrossCutting.Leaderboard),
		DevTools = require(Services.DevTools),
	}
end

return HarnessModules
