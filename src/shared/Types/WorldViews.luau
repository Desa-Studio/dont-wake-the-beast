--!strict
-- WorldViews: what the controllers that draw the map ask of each other (spec 003). ClientContext makes
-- a controller of each.
local Creature = require(script.Parent.Creature)

-- A view that shows less on a slow device.
export type Detailed = {
	-- How much of it shows from now on (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
}

-- The drawing of a beast with a mutation in the pen of plot `plot`.
export type PenMutant = { read plot: number, read mutation: string, read drawing: Model }

-- What PenView shows its peers.
export type Pens = Detailed & {
	-- The beasts with a mutation drawn now, in a new list. Ask a few times per second, not every frame:
	-- a drawing that is no longer in the list may be in another pen.
	read mutants: () -> { PenMutant },
}

-- What AmbienceView shows its peers.
export type Ambience = {
	-- With "Low" nothing casts a shadow, the dearest of the light (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
}

export type Scenery = {
	-- How much of the scenery moves from now on: nothing at its lowest (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
}

export type CartShow = {
	-- A drawing of cart `index` standing still with its wheels on `ground`, without a parent: the
	-- caller owns it. nil for a cart that does not exist.
	read display: (index: number, ground: CFrame) -> Model?,
}

-- Makes the pieces of the voxel map.
export type MapPieces = {
	-- Whether every piece is made, or waited for long enough.
	read isReady: () -> boolean,
	-- Whether the piece is still being made: a phone on a bad network gets some meshes late.
	read isComing: (name: string) -> boolean,
	-- A new model of the piece, around the origin of the world, or nil when its mesh is not there.
	read make: (name: string, tint: Color3?) -> Model?,
	-- Takes `model`, which stands in `home`, out of the world while the player is too far to make it out:
	-- it is a piece, or it shows as far as the piece `like`.
	read keep: (model: Model, home: Instance, like: string?) -> (),
	-- How far the pieces show from now on (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
}

return {}
