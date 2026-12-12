--!strict
-- Game-wide constants: the title shown to players and the server size.

export type GameConfig = {
	Title: string,
	MaxPlayers: number,
}

local Game: GameConfig = table.freeze({
	Title = "Don't Wake the Beast!",
	MaxPlayers = 8,
})

return Game
