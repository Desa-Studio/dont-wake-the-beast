--!strict
-- Loads: what the beasts of the arms and of the carts weigh, for Poses to bend who carries them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CreatureView = require(ReplicatedStorage.Shared.Config.CreatureView)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local CartRules = require(ReplicatedStorage.Shared.Rules.CartRules)
local SizeRules = require(ReplicatedStorage.Shared.Rules.SizeRules)

local Loads = {}

-- What each cart carries, by its owner.
local cargo: { [number]: number } = {}

-- What the beast of `model` weighs, or 0 for one of a species nobody knows.
function Loads.weightOf(model: Instance): number
	local species = model:GetAttribute("Species")
	if type(species) ~= "string" or not BeastRegistry.has(species) then
		return 0
	end
	local size = model:GetAttribute(CreatureView.SizeAttribute)
	return SizeRules.weight(species, SizeRules.read(if type(size) == "string" then size else nil))
end

-- Adds up what every cart carries, from the beasts `carried` and who has each one.
function Loads.weigh(carried: { [Model]: number })
	table.clear(cargo)
	for model, carrier in carried do
		if model:GetAttribute("CartSlot") ~= nil then
			cargo[carrier] = (cargo[carrier] or 0) + Loads.weightOf(model)
		end
	end
end

-- The weight that the cart of `userId` slows them down with.
function Loads.ofCart(userId: number): number
	return CartRules.loadWeight(cargo[userId] or 0)
end

return Loads
