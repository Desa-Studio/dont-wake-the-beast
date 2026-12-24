--!strict
-- WorldViews: what the controllers that draw the map ask of each other (spec 003). ClientContext makes
-- a controller of each.
local Creature = require(script.Parent.Creature)
local Packages = require(script.Parent.Packages)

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

-- A light of the place, in the numbers of Config/Ambience, which this layer cannot require.
export type Light = {
	read ClockTime: number,
	read Brightness: number,
	read Ambient: Color3,
	read OutdoorAmbient: Color3,
	read Shift: Color3,
	read Density: number,
	read Haze: number,
	read Air: Color3,
	read Decay: Color3,
	read Tint: Color3,
	read Saturation: number,
	read Sky: { read Side: string, read Up: string, read Down: string },
	read Stars: number?,
	read KeepsSky: boolean?,
}

-- What may lay its light over that of the biome (spec 007), from the lowest.
export type AmbienceLayer = "weather" | "giant" | "night"

-- What AmbienceView shows its peers.
export type Ambience = {
	-- With "Low" nothing casts a shadow, the dearest of the light (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
	-- Lays `share`, from 0 to 1, of the light `look` over that of the place, or takes the layer `name`
	-- away without one. Nobody else writes on Lighting: who wants it to change by and by says so in every
	-- frame. The night goes over the giant, the giant over the weather and the weather over the biome.
	read setLayer: (name: AmbienceLayer, look: Light?, share: number) -> (),
}

export type Scenery = {
	-- How much of the scenery moves from now on: nothing at its lowest (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
	-- Stops what floats in the air of a stage while its weather falls, or lets it float again.
	read hushAir: (isHushed: boolean) -> (),
}

-- The weather of a stage in its turn (spec 007, W1).
export type Weather = {
	-- With "Low" only its light and a few drops are left.
	read setDetail: (detail: Creature.Detail) -> (),
	-- Fires with the weather the player walked into, or that began round them, and with nil when it is over.
	read Changed: Packages.Signal<string?>,
}

export type CartShow = {
	-- A drawing of cart `index` standing still with its wheels on `ground`, without a parent: the
	-- caller owns it. nil for a cart that does not exist.
	read display: (index: number, ground: CFrame) -> Model?,
}

-- Draws over each pen the look of its owner's rebirths (spec 007, P1).
export type Plots = {
	-- Builds the player's own pen again after a rebirth, in about two seconds. Without a call, the pen does
	-- so by itself some seconds after the rebirth.
	read grow: () -> (),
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
