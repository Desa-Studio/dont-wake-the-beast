--!strict
-- BeastView: what the controller that draws the beasts offers its peers; ClientContext wraps it.
local Beast = require(script.Parent.Beast)
local Creature = require(script.Parent.Creature)
local Packages = require(script.Parent.Packages)

type Signal<T...> = Packages.Signal<T...>

-- A sleeping beast near the camera, and the server's body of it, which a mark over it adorns.
export type NearBeast = {
	read id: string,
	read species: string,
	-- The mutation the server shows on it, or nil without one.
	read mutation: string?,
	-- The size the server shows on it, or nil when it is a normal one.
	read size: string?,
	-- The biome it wandered into, for a stray (spec 007).
	read stray: string?,
	read position: Vector3,
	read body: BasePart,
	-- How far over the middle of its body its drawing reaches, at its size.
	read top: number,
}

-- The least and the greatest corners of a drawing, from its pivot along its axes.
export type Box = { read low: Vector3, read high: Vector3 }

-- A drawing of a beast that a peer asks BeastView for.
export type DrawingSpec = {
	read name: string,
	read species: string?,
	read mutation: string?,
	-- The `Size` attribute as the server wrote it; unknown is drawn normal.
	read size: string?,
	-- The clip it plays from the start; without one it stays still and asleep.
	read clip: string?,
	-- Whether its blocks go in one piece, for a drawing that moves in every frame: it is moved with
	-- `placeDrawings`. A creature takes no notice.
	read whole: boolean?,
}

-- A carried beast as whoever draws it knows it: asked about in every frame, it does not read the
-- attributes of its model again.
export type CarriedBeast = {
	read drawing: Model,
	read id: string?,
	read species: string?,
	read carrier: number,
	-- The mood the server shows, and whether it is up, which only happens in a cart.
	read mood: string?,
	read awake: boolean,
	-- Its box as it stands, or nil for one that never does.
	read standing: Box?,
}

-- What a drawing may show on its face: an eye open as it lies, furious as it stands, or as it is.
export type Face = "Peek" | "Furious" | "Plain"

export type BeastViewApi = {
	-- The id of the nearest beast the local player can capture: Sleeping or Loose, with its body
	-- streamed in, within Config/Trip.CaptureDistance. nil when there is none.
	read nearestCapturable: () -> string?,
	-- The state of the beast with that id as the server last showed it, or nil when unknown.
	read stateOf: (beastId: string) -> Beast.State?,
	-- Every model of a Carried beast with a carrier, and that carrier's UserId.
	read carried: () -> { [Model]: number },
	-- The Sleeping beasts with a body and a species within `radius` studs of the camera.
	read sleepingNear: (radius: number) -> { NearBeast },
	-- A new drawing of the beast `spec` says, without a parent: the caller owns it and destroys
	-- it. Its Model:GetScale() is the scale of its size; a caller with less room scales it from
	-- there with ScaleTo, and what moves in it follows.
	read buildDrawing: (spec: DrawingSpec) -> Model,
	-- Whether a beast of `species`, with a mutation or without one, is drawn as its creature now. Its
	-- meshes take a moment to arrive: a drawing asked for before that is of blocks for good. One of a
	-- mutation whose own meshes come later changes by itself, in place: see `Dressed`.
	read isCreature: (species: string?) -> boolean,
	-- Has a drawing built with a clip play `clip`. One of blocks has no clips: it breathes and
	-- blows its bubble in `Sleep` and is still in any other. A still drawing stays still.
	read playDrawing: (drawing: Model, clip: string) -> (),
	-- Has a drawing show `face` whenever it goes with its clip. One of blocks, or with no face, has none.
	read faceDrawing: (drawing: Model, face: Face) -> (),
	-- Has the clips of a drawing go `pace` times as fast as they were made, whatever clip it plays: for
	-- one that is drawn smaller than the ground it covers. It is 1 until somebody calls this.
	read paceDrawing: (drawing: Model, pace: number) -> (),
	-- The box of a drawing built with a clip as its creature stands, at the scale the drawing has now;
	-- nil for one of blocks, which has the same shape awake and asleep.
	read standingBox: (drawing: Model) -> Box?,
	-- Puts the pivot of each of `drawings` where `pivots`, in the same order, says, all at once. What a
	-- creature does not show stays behind until it does.
	read placeDrawings: (drawings: { Model }, pivots: { CFrame }) -> (),
	-- How much of every drawing shows from now on, of those there are and of the new ones.
	read setDetail: (detail: Creature.Detail) -> (),
	-- The drawing of a beast that lies in the world, or nil while it has none.
	read drawingOf: (model: Model) -> Model?,
	-- The box of what shows of a drawing as it is now.
	read boxOf: (drawing: Model) -> Box,
	-- The scale a colossus was drawn at when somebody took it, told once; nil for any other beast.
	read takeColossus: (model: Model) -> number?,
	-- Every Loose beast the local player may catch, with its body: not the ones they lost.
	read catchable: () -> { [Model]: BasePart },
	-- Moves what a carried beast that sleeps badly shows, over its drawing, on by `seconds`, and returns
	-- how far its body is off the place it is held at.
	read unrest: (beast: CarriedBeast, seconds: number) -> CFrame,
	-- Whether the sleeping beast of `body`, as sleepingNear gives it, heard the player sprint and still knows
	-- about them: the server refuses its capture.
	read hasHeard: (body: BasePart) -> boolean,
	-- Has the drawing of `model` throw its tantrum, or shake for `seconds` when enough others do.
	read shake: (model: Model, seconds: number) -> (),
	-- Fires with the model of a carried beast that got away awake, once its drawing is in the
	-- world.
	read Escaped: Signal<Model>,
	-- Fires with a drawing, of whoever owns it, that has just changed into its mutation: its box is
	-- another, mostly a bigger one.
	read Dressed: Signal<Model>,
	-- Fires with the model of a beast that begins to grow out of the ground in front of the player.
	read Sprouted: Signal<Model>,
}

return {}
