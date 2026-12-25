--!strict
-- BedRules: where the bed of each pen stands, how a beast fits in it and what the nap of its owner is at
-- (spec 010, P). Services say who sleeps and until when; this only reads it.
local Bed = require(script.Parent.Parent.Config.Bed)
local CreatureView = require(script.Parent.Parent.Config.CreatureView)
local Economy = require(script.Parent.Parent.Types.Economy)
local PenWalkRules = require(script.Parent.PenWalkRules)
local WorldLayout = require(script.Parent.WorldLayout)

-- Who sleeps in a bed, as it lay down, and when it wakes up on the clock the client shares with the server.
export type Nap = {
	read species: string,
	read mutation: string?,
	-- The size it lay down with and the one it wakes up with; nil is the normal one.
	read size: string?,
	read grown: string?,
	read wakesAt: number,
}

type Timed = { read wakesAt: number }

export type State = "Empty" | "Asleep" | "Awake"

-- The clock of a client may be this far behind that of the server, in seconds.
local LATE = 2

local BedRules = {}

-- The ground under the middle of the bed of plot `index`, turned as the bed is.
function BedRules.place(index: number): CFrame
	return CFrame.new(WorldLayout.plot(index).origin.x + Bed.At.X, Bed.At.Y, Bed.At.Z)
end

-- Where who sleeps on the bed of plot `index` lies: over the ground under its middle, with +X to the pillow and
-- a little to who looks.
function BedRules.lying(index: number): CFrame
	return BedRules.place(index) * CFrame.Angles(0, math.rad(Bed.Turn), 0)
end

-- Where a player stands to use the bed of plot `index`, inside its pen.
function BedRules.spot(index: number): WorldLayout.Point
	return { x = BedRules.place(index).X, z = Bed.SpotZ }
end

-- Where the beast that leaps from the bed of plot `index` lands in its pen, facing the plaza, as a beast of the
-- pen that walks.
function BedRules.landing(index: number): PenWalkRules.Walk
	local spot = BedRules.spot(index)
	return { x = spot.x, z = spot.z, heading = 0, moving = true, asleep = false }
end

-- How many times its size a beast is drawn in the bed, by `size`, how much room its normal one takes: across,
-- tall and long. It is the same for all its sizes, so that growing always shows.
function BedRules.fit(size: Vector3): number
	local room = Bed.Most / (size * CreatureView.Sizes.Large)
	return math.min(Bed.Times, room.X, room.Y, room.Z)
end

-- Where the sign of the bed at `bed` hangs for a camera at `camera`, near it: before the whole bed, whatever side
-- it looks from, so that neither the wood nor the blanket covers it.
function BedRules.signUnder(bed: CFrame, camera: Vector3): Vector3
	local to = bed:PointToObjectSpace(camera)
	local flat = Vector3.new(to.X, 0, to.Z)
	-- Right over the bed, any side does: that of the pen.
	local way = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	local reach = (math.abs(way.X) * Bed.Size.X + math.abs(way.Z) * Bed.Size.Z) / 2
	local at = way * (reach + Bed.SignOut) + Vector3.yAxis * Bed.SignHigh
	return (bed * CFrame.new(at)).Position
end

-- What the bed of `nap` shows at `now`.
function BedRules.stateOf(nap: Timed?, now: number): State
	if nap == nil then
		return "Empty"
	end
	return if now < nap.wakesAt then "Asleep" else "Awake"
end

-- Whether a beast that leaves the bed at `now` slept to the end, and did not leave because it was sold.
function BedRules.isRested(nap: Timed, now: number): boolean
	return now >= nap.wakesAt - LATE
end

-- The nap `woke` woke up from while its owner was away: it is over, and the bed shows it once more.
function BedRules.napOf(woke: Economy.Woke): Nap
	return {
		species = woke.species,
		mutation = woke.mutation,
		size = if woke.size == "Large" then nil else "Small",
		grown = woke.size,
		wakesAt = 0,
	}
end

-- Whether the pen that holds `entries` still has the one that slept `nap`, as it woke up: it may have been sold.
function BedRules.isIn(nap: Nap, entries: { Economy.PenEntry }): boolean
	for _, entry in entries do
		if
			entry.species == nap.species
			and entry.mutation == nap.mutation
			and entry.size == nap.grown
			and entry.wakesAt == nil
		then
			return true
		end
	end
	return false
end

-- How many times bigger than `size` a beast of size `grown` is.
function BedRules.grown(size: string?, grown: string?): number
	local sizes = CreatureView.Sizes
	return (sizes[grown or ""] or 1) / (sizes[size or ""] or 1)
end

return BedRules
