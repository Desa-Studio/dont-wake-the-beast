--!strict
-- WorldViews: what the controllers that draw the map ask of each other (spec 003). ClientContext makes
-- a controller of each.
local Creature = require(script.Parent.Creature)
local Haptic = require(script.Parent.Haptic)

-- A view that shows less on a slow device.
export type Detailed = {
	-- How much of it shows from now on (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
}

-- How hard the camera shakes and for how long, in times a bump of the way.
export type Shake = { read Seconds: number, read Studs: number }

-- What the effects show for their peers.
export type EffectsApi = Detailed & {
	-- A burst of the color of a mutation at `at`, the bigger the rarer: for a capture or a first delivery.
	read burst: (mutation: string, at: CFrame) -> (),
	-- Papers in the air at `at`, some of them of `color`: something of a player went well.
	read cheer: (at: CFrame, color: Color3) -> (),
	-- Shakes the camera of the player, unless it already shakes harder.
	read shake: (strength: Shake) -> (),
	-- Whether the phone or the gamepad of the player vibrates from now on, and has them feel `name` (spec 013).
	read setVibration: (on: boolean) -> (),
	read vibrate: (name: Haptic.Name) -> (),
}

-- The drawing of a beast with a mutation in the pen of plot `plot`.
export type PenMutant = { read plot: number, read mutation: string, read drawing: Model }

-- What PenView shows its peers.
export type Pens = Detailed & {
	-- The beasts with a mutation drawn now, in a new list. Ask a few times per second, not every frame:
	-- a drawing that is no longer in the list may be in another pen.
	read mutants: () -> { PenMutant },
}

export type Groups = {
	-- Whether the sound effects and the music are heard from now on (decision D98 of spec 001).
	read setGroups: (sound: boolean, music: boolean) -> (),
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
export type AmbienceLayer = "weather" | "hour" | "giant" | "omen" | "dusk" | "night"

-- What AmbienceView shows its peers.
export type Ambience = {
	-- With "Low" nothing casts a shadow, the dearest of the light (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
	-- Lays `share`, from 0 to 1, of the light `look` over that of the place, or takes the layer `name`
	-- away without one. Nobody else writes on Lighting: who wants it to change by and by says so in every
	-- frame. The night goes over the giant, the giant over the weather and the weather over the biome.
	read setLayer: (name: AmbienceLayer, look: Light?, share: number) -> (),
}

-- How a giant breathes when it does not sleep in peace (spec 007, G1): how many times as deep and as fast
-- as asleep, and how much taller it is held on top of that, as a share of its height.
export type Stir = { read depth: number, read pace: number, read push: number }

export type Scenery = {
	-- How much of the scenery moves from now on: nothing at its lowest (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
	-- Makes the pieces `names`, which are one giant, breathe as `stir` says from now on, or as they sleep
	-- without it. It never jumps: another pace goes on from where the breath is.
	read stir: (names: { string }, stir: Stir?) -> (),
	-- How far over its place at rest what is at `height` of the piece `name` is now, in studs; nil while it
	-- is not drawn.
	read liftOf: (name: string, height: number) -> number?,
	-- Stops what floats in the air of a stage while its weather falls, or lets it float again.
	read hushAir: (isHushed: boolean) -> (),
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

-- A beast on its way from the bed to the pen. `wasIn`: it woke up while the player was away, so the pen may show
-- it already.
export type Riser = {
	read species: string,
	read mutation: string?,
	read size: string?,
	read wasIn: boolean,
}

-- What BedView tells of the bed of plot `index` (spec 010, P).
export type Beds = {
	-- The beast that slept in it, as it is once it is bigger, until it leaps into the pen: the pen does not show
	-- it yet.
	read rising: (index: number) -> Riser?,
	-- The species of the beast that has just leapt from it into the pen, told once: it comes from there, and
	-- who asks draws it from then on.
	read takeLeap: (index: number) -> string?,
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
	-- Shows too what can be made out from `place`, for a film far from the player, until it is told nil; and
	-- whether all of that is in the world: it comes a few pieces each frame.
	read visit: (place: Vector3?) -> (),
	read isDressed: () -> boolean,
	-- The parts of the pieces in the world, by their size, within `studs` of `place`.
	read around: (place: Vector3, studs: number) -> { BasePart },
	-- How far the pieces show from now on (decision D98 of spec 001).
	read setDetail: (detail: Creature.Detail) -> (),
}

return {}
