--!strict
-- HazardRules: how much of the sleep bar a hazard of the way home takes.
local Trip = require(script.Parent.Parent.Config.Trip)
local TripTypes = require(script.Parent.Parent.Types.Trip)

-- What each hazard takes, by name, so that a name Config does not have is found and refused.
local BUMPS: { [string]: number } = {
	pothole = Trip.Bumps.pothole,
	rock = Trip.Bumps.rock,
	ram = Trip.Bumps.ram,
	jump = Trip.Bumps.jump,
	guard = Trip.Bumps.guard,
}
table.freeze(BUMPS)

local HazardRules = {}

-- The points `kind` takes from the bar: its Bumps value, SprintBumpFactor times over while
-- sprinting (but a guard: she bites who she catches the same), less the share `reduction` (Suspension). Throws on a hazard Bumps does not have.
function HazardRules.loss(kind: TripTypes.Hazard, sprinting: boolean, reduction: number): number
	local amount = BUMPS[kind]
	if amount == nil then
		error(`HazardRules.loss: unknown hazard "{kind}"`, 2)
	end
	local factor = if sprinting and kind ~= "guard" then Trip.SprintBumpFactor else 1
	return amount * factor * (1 - reduction)
end

return HazardRules
