--!strict
-- StateKeys: every key of a player's own state that the server replicates to that player's
-- client. PlayerStateSync refuses to write any other, and ClientState refuses to read it.

local StateKeys: { string } = {
	-- The beasts the player is carrying.
	"cargo",
	-- The beasts in the player's pen.
	"pen",
}
table.freeze(StateKeys)

return StateKeys
