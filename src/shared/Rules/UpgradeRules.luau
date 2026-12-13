--!strict
-- UpgradeRules: what each level of an upgrade costs, what it gives and whether a player can buy
-- the next one (decision D65). Every level is a whole number from 0 to the upgrade's MaxLevel.
local Economy = require(script.Parent.Parent.Config.Economy)
local Trip = require(script.Parent.Parent.Config.Trip)
local Upgrades = require(script.Parent.Parent.Config.Upgrades)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)

type UpgradeName = EconomyTypes.UpgradeName

-- What a purchase depends on: the upgrade, its level now, the player's balance and whether they
-- have a cart.
export type BuyInput = {
	read name: UpgradeName,
	read level: number,
	read coins: number,
	read hasCart: boolean,
}

-- Reason: Config/Upgrades is a record of the six upgrades; read here by their names.
local CONFIGS = (Upgrades :: any) :: { [string]: Upgrades.UpgradeConfig }

local UpgradeRules = {}

-- The config of upgrade `name`, after checking that `level` is one of its levels. Throws otherwise.
local function configOf(name: UpgradeName, level: number, caller: string): Upgrades.UpgradeConfig
	local config = CONFIGS[name]
	if config == nil then
		error(`UpgradeRules.{caller}: unknown upgrade {tostring(name)}`, 3)
	end
	if not (level >= 0 and level <= config.MaxLevel and level % 1 == 0) then
		local range = `a whole number from 0 to {config.MaxLevel}`
		error(`UpgradeRules.{caller}: the level of {name} must be {range}, got {level}`, 3)
	end
	return config
end

-- The price of level `level` + 1 of upgrade `name`; nil when `level` is its last.
function UpgradeRules.price(name: UpgradeName, level: number): number?
	local config = configOf(name, level, "price")
	return if level < config.MaxLevel then config.Prices[level + 1] else nil
end

-- What upgrade `name` gives at `level`: Step per level.
function UpgradeRules.effect(name: UpgradeName, level: number): number
	return configOf(name, level, "effect").Step * level
end

-- Whether the player of `input` can buy the next level, and why not: max_level, needs_cart and
-- no_coins, in that order.
function UpgradeRules.canBuy(input: BuyInput): (boolean, string?)
	local config = configOf(input.name, input.level, "canBuy")
	local price = UpgradeRules.price(input.name, input.level)
	if price == nil then
		return false, "max_level"
	end
	if config.NeedsCart and not input.hasCart then
		return false, "needs_cart"
	end
	if input.coins < price then
		return false, "no_coins"
	end
	return true, nil
end

-- How many beasts a pen holds with the Pen upgrade at `penLevel`.
function UpgradeRules.penCapacity(penLevel: number): number
	return Economy.PenStart + UpgradeRules.effect("Pen", penLevel)
end

-- How many Calm charges a player has with the Calm Kit at `calmKitLevel`, never above
-- CalmChargesMax.
function UpgradeRules.calmCharges(calmKitLevel: number): number
	local charges = Trip.CalmCharges + UpgradeRules.effect("CalmKit", calmKitLevel)
	return math.min(charges, Economy.CalmChargesMax)
end

return UpgradeRules
