--!strict
-- TrainingNeeds: the Speed each species turns Easy with for the player (Rules/TrainRules), looked for once.
-- Each takes dozens of marks, too much for TrainingGoal to ask again every time it looks, and only the plot
-- and whether the cart comes along change it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local TrainRules = require(ReplicatedStorage.Shared.Rules.TrainRules)

-- What stands for no Speed at all.
local NEVER = math.huge

local TrainingNeeds = {}

-- Returns what says, for the player of a haul, what each species needs.
function TrainingNeeds.new(): (haul: HaulRules.Haul) -> TrainRules.NeedOf
	-- What was found, NEVER for a species no Speed makes Easy, and the plot and cart it is for.
	local found: { [string]: number } = {}
	local foundFor: string? = nil
	return function(haul: HaulRules.Haul): TrainRules.NeedOf
		local from = `{haul.home.x} {haul.home.z} {haul.inCart}`
		if from ~= foundFor then
			found, foundFor = {}, from
		end
		return function(species: string): number?
			local need = found[species] or TrainRules.needFor(haul, species) or NEVER
			found[species] = need
			return if need < NEVER then need else nil
		end
	end
end

return TrainingNeeds
