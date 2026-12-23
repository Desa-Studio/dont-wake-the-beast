--!strict
-- SizeRules: which size a beast is born with and what that size does to its weight, to its coins
-- and to how big it is (decision D96). A beast without a size is normal and changes nothing.
local CreatureView = require(script.Parent.Parent.Config.CreatureView)
local Sizes = require(script.Parent.Parent.Config.Sizes)
local Beast = require(script.Parent.Parent.Types.Beast)
local BeastRegistry = require(script.Parent.BeastRegistry)

local SizeRules = {}

-- How much a beast of `speciesId` and `size` weighs. Throws for a species the game does not have.
function SizeRules.weight(speciesId: string, size: Beast.Size?): number
	return BeastRegistry.get(speciesId).weight * (if size then Sizes[size].Weight else 1)
end

-- What the coins a beast of `size` makes are multiplied by.
function SizeRules.coins(size: Beast.Size?): number
	return if size then Sizes[size].Coins else 1
end

-- Returns the size a beast is born with for `roll`, a number from 0 to 1: the smallest first, each
-- one below the sum of its Chance and those before it, or nil, a normal one, above them all.
function SizeRules.sizeFor(roll: number): Beast.Size?
	local below = 0
	for _, size in Beast.Sizes do
		below += Sizes[size].Chance
		if roll < below then
			return size
		end
	end
	return nil
end

-- How many times the size of a normal beast one of `size` is: the server's body and the client's
-- drawing grow alike, so its feet stay on the ground.
function SizeRules.scale(size: Beast.Size?): number
	return if size then CreatureView.Sizes[size] else 1
end

return SizeRules
