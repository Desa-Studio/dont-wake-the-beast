--!strict
-- Attacks: what a modified client may ask for and the refusal it gets, one row each. Every action has
-- one at least, and every code of RefusalCodes too, but for those of `unreachable`.
local AttackTypes = require(script.AttackTypes)
local Dreams = require(script.Dreams)
local Economy = require(script.Economy)
local Giant = require(script.Giant)
local Goals = require(script.Goals)
local Peddler = require(script.Peddler)
local Shop = require(script.Shop)
local Trip = require(script.Trip)

export type Attack = AttackTypes.Attack

export type AttackList = {
	read all: { Attack },
	-- `action code` → why no request gets that answer today.
	read unreachable: { [string]: string },
}

local all: { Attack } = {}
for _, lists in { Trip, Economy, Dreams, Goals, Shop, Giant, Peddler } do
	for _, list in lists do
		table.move(list, 1, #list, #all + 1, all)
	end
end

local Attacks: AttackList = {
	all = all,
	unreachable = {
		["BuyBiome not_available"] = "this server has every biome the schema takes (BiomeRules.spec)",
	},
}

return Attacks
