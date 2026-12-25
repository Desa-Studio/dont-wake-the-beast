--!strict
-- Dreams: the Dream Bed (spec 010, P): the one bed of a pen, where a beast sleeps, also with the game closed,
-- and wakes up one size bigger.

export type DreamsConfig = {
	-- How long each dream of a player lasts, in seconds: the first ones in their order, and the last one from
	-- there on.
	read Seconds: { number },
}

-- The first two end while the player is still there, and teach that the wait brings something; the rest take
-- a night.
local Dreams: DreamsConfig = table.freeze({
	Seconds = table.freeze({ 600, 3600, 28800 }),
})

return Dreams
