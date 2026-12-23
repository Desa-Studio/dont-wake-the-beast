--!strict
-- Movement: how fast a player walks, how much weight slows them down, how far a service may bend
-- that speed and how the server watches the movement of a player who carries a beast.

export type MovementConfig = {
	-- Studs per second of a player who carries nothing and has no upgrade.
	read BaseWalkSpeed: number,
	-- The range of the factor a service may multiply the base speed by.
	read MinFactor: number,
	read MaxFactor: number,
	-- The most a Common beast of Meadow may slow down a new player, as a share of the speed.
	read CommonMeadowMaxSlow: number,
	-- The Speed at which a player walks twice as fast as a new one.
	read SpeedHalf: number,
	-- How much weight a player can carry: CarryBase plus CarryPerSpeed for each point of Speed.
	read CarryBase: number,
	read CarryPerSpeed: number,
	-- How often the server sets the speed and watches the movement.
	read CheckSeconds: number,
	-- How often the server looks at who stands in a delivery zone or on a collect plate: often enough
	-- that nobody runs across one, 6 studs deep, between two looks.
	read ZoneCheckSeconds: number,
	-- Studs beyond the speed that the watch lets pass in each check.
	read MoveSlack: number,
	-- How many warnings within MoveWarnSeconds cancel a trip.
	read MoveWarnings: number,
	read MoveWarnSeconds: number,
	-- How long after a character respawns the watch does not count.
	read RespawnGraceSeconds: number,
}

local Movement: MovementConfig = table.freeze({
	BaseWalkSpeed = 16,
	MinFactor = 0.35,
	MaxFactor = 3,
	CommonMeadowMaxSlow = 0.1,
	SpeedHalf = 2000,
	CarryBase = 100,
	CarryPerSpeed = 0.1,
	CheckSeconds = 0.2,
	ZoneCheckSeconds = 0.1,
	MoveSlack = 10,
	MoveWarnings = 3,
	MoveWarnSeconds = 10,
	RespawnGraceSeconds = 2,
})

return Movement
