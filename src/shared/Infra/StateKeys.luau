--!strict
-- StateKeys: every key of a player's own state that the server replicates to that player's
-- client. PlayerStateSync refuses to write any other, and ClientState refuses to read it.

local StateKeys: { string } = {
	-- The beasts the player is carrying.
	"cargo",
	-- The beasts in the player's pen.
	"pen",
	-- The sleep bar of each beast the player carries: a list of Types/Trip.TripBeast.
	"trip",
	-- How many Calm charges the player has left.
	"calmCharges",
	-- The Calm in progress, a Types/Trip.CalmView; cleared while there is none.
	"calm",
	-- The number of the player's plot, for the weight indicator.
	"plot",
}
table.freeze(StateKeys)

return StateKeys
