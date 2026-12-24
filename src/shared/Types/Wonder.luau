--!strict
-- Wonder: what the whole server is told of the beasts worth running for (spec 007, J4): the rare ones
-- that sleep somewhere and the star that is about to fall on one. Every instant is server time (D53).
local Beast = require(script.Parent.Beast)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- What a beast is worth running for: its mutation or, whatever that is, being a Legendary.
export type Kind = Beast.Mutation | "Legendary"

-- A rare beast that sleeps: state key `wonders` is a list of these. A client may be too far for its model
-- to have come.
export type WonderView = {
	read id: string,
	read species: string,
	read kind: Kind,
	read biome: string,
	read x: number,
	read z: number,
	-- When it became one, and whether a star made it.
	read at: number,
	read fell: boolean,
}

-- The star on its way: state key `star`, cleared a moment after it fell. The beast it falls on may be
-- another one from a message to the next, and nobody knows its `kind` before it falls.
export type StarView = {
	read id: string,
	read species: string,
	read biome: string,
	read x: number,
	read z: number,
	-- When it falls.
	read at: number,
	read kind: Beast.Mutation?,
}

export type WondersApi = {
	-- Calls a star now, WarnSeconds before it falls (DevTools). False when one is on its way or there is
	-- no beast it can fall on.
	read callStar: () -> boolean,
}

-- What the client knows of all that: Controllers/WonderControls.
export type WonderControlsApi = {
	-- The rare beasts that sleep now.
	read all: () -> { WonderView },
	-- The star on its way, or nil.
	read star: () -> StarView?,
	-- Fires with a rare beast that has just come, by birth or by a star: never with one that was there
	-- before the player.
	read Appeared: Signal<WonderView>,
	-- Fires with a star when it is called, and when it falls.
	read StarCalled: Signal<StarView>,
	read StarFell: Signal<StarView>,
}

return {}
