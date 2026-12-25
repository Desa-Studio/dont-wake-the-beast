--!strict
-- Game-wide constants: the title shown to players and the server size.

export type GameConfig = {
	read Title: string,
	read MaxPlayers: number,
}

local Game: GameConfig = table.freeze({
	Title = "Carry a Sleeping Beast",
	MaxPlayers = 8,
})

return Game
