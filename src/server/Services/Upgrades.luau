--!strict
-- Upgrades: the level of each upgrade a player bought with coins and what it gives; publishes
-- each purchase as UpgradeBought. Until R001-T038 fills it, it is a skeleton: every upgrade is at
-- level 0 and gives nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

type ServerContext = Context.ServerContext
type Session = Context.Session
type Signal<T...> = Packages.Signal<T...>

local upgradeBought: Signal<Session, Economy.UpgradeName, number> = Signal.new()

local Upgrades = {}

Upgrades.name = "Upgrades"

-- Fires after a purchase with the upgrade and its new level.
Upgrades.UpgradeBought = upgradeBought

-- Stores dependencies and creates state. Must not yield.
function Upgrades.init(_context: ServerContext) end

-- Connects events and starts loops.
function Upgrades.start() end

-- The level of upgrade `name` of the player of `session`.
function Upgrades.levelOf(_session: Session, _name: Economy.UpgradeName): number
	return 0
end

-- What upgrade `name` gives the player of `session` at their level.
function Upgrades.effect(_session: Session, _name: Economy.UpgradeName): number
	return 0
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local service: Context.UpgradesService = Upgrades

return service
