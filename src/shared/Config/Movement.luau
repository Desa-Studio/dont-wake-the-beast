--!strict
-- Movement: how fast a player walks and how far a service may bend that speed.

export type MovementConfig = {
	-- Studs per second of a player who carries nothing and has no upgrade.
	read BaseWalkSpeed: number,
	-- The range of the factor a service may multiply the base speed by.
	read MinFactor: number,
	read MaxFactor: number,
}

local Movement: MovementConfig = table.freeze({
	BaseWalkSpeed = 16,
	MinFactor = 0.35,
	MaxFactor = 3,
})

return Movement
