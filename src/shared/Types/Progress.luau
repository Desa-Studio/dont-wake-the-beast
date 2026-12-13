--!strict
-- Progress: the shared types of the treadmill, the Speed it trains and the rebirths.

-- Speed while a player trains, as a function of time (decision D71): `at` and `boostedUntil` are
-- server time; until `boostedUntil` the player gains DrinkFactor times `rate`.
export type Training = {
	read speed: number,
	read at: number,
	read rate: number,
	read boostedUntil: number,
}

-- Why a rebirth was refused, in the order the server checks (decision D73).
export type RebirthRefusal =
	"max_rebirths"
	| "carrying"
	| "training"
	| "needs_speed"
	| "needs_coins"

return {}
