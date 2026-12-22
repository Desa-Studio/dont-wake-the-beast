--!strict
-- EscapeRules: which cargo is worth an escape window and how many windows a trip has (spec,
-- «Escape»; decision D89).
local Beast = require(script.Parent.Parent.Types.Beast)
local TutorialRules = require(script.Parent.TutorialRules)

-- What the rule needs of each beast a player carries.
export type Cargo = { { read species: string, read mutation: Beast.Mutation? } }

local EscapeRules = {}

-- Whether any beast of `cargo` is Rare or better, or mutated. Throws for a species the game lacks.
function EscapeRules.isValuable(cargo: Cargo): boolean
	for _, beast in cargo do
		if beast.mutation ~= nil or TutorialRules.isRare(beast.species) then
			return true
		end
	end
	return false
end

-- Whether `cargo` gets a window when it is about to get away: a trip that already used its Second
-- Chance has no other.
function EscapeRules.opensWindow(cargo: Cargo, usedThisTrip: boolean): boolean
	return not usedThisTrip and EscapeRules.isValuable(cargo)
end

return EscapeRules
