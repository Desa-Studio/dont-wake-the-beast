--!strict
-- Rings: a ring of light on the ground, of three uneven arcs (spec 007, J4). It is born small and fat, gets
-- most of its size in the first fifth of its life and ends as its arcs let go one after another; or it
-- closes on the spot where something is about to fall. The light of the place does not change its color.
local Rings = {}

-- Of each arc: its share of the ring, where it starts and when it lets go, in shares.
local ARCS: { { read share: number, read start: number, read letsGo: number } } = {
	table.freeze({ share = 0.38, start = 0, letsGo = 0.5 }),
	table.freeze({ share = 0.33, start = 0.39, letsGo = 0.62 }),
	table.freeze({ share = 0.27, start = 0.72, letsGo = 0.74 }),
}
table.freeze(ARCS)
-- How long an arc takes to go, of the life of the ring.
local GOES = 0.26
-- When it has the size it is born to and how much that is; how thin its band ends.
local BORN, BORN_SIZE, FIRST_SIZE, THIN = 0.2, 0.3, 0.55, 0.18
-- When the band starts to thin, and how long that takes.
local FAT_UNTIL, THINS = 0.12, 0.7
-- How wide the band of one that closes is as it starts and as it ends, in shares of `width`.
local CLOSING_FROM, CLOSING_TO = 0.35, 1
local THICK = 0.15
-- The most of its radius the band takes: more, and it is a disc.
local MOST_BAND = 0.3
-- It lies on the ground.
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)

-- `lie` is how its arcs lie around their spot.
export type Ring = { read arcs: { CylinderHandleAdornment }, read lie: CFrame }

local function out(share: number): number
	return 1 - (1 - math.clamp(share, 0, 1)) ^ 3
end

-- A new ring of `color` around `spot`, `up` studs over its middle; out until it is drawn.
function Rings.build(spot: BasePart, color: Color3, up: number): Ring
	local arcs = {}
	for index in ARCS do
		local arc = Instance.new("CylinderHandleAdornment")
		arc.Name = `Arc{index}`
		arc.Color3 = color
		arc.Height = THICK
		arc.Visible = false
		arc.Adornee = spot
		arc.Parent = spot
		table.insert(arcs, arc)
	end
	return { arcs = arcs, lie = CFrame.new(0, up, 0) * FLAT }
end

-- Puts `ring` around another `spot`, in another `color`.
function Rings.wear(ring: Ring, spot: BasePart, color: Color3)
	for _, arc in ring.arcs do
		arc.Color3 = color
		arc.Adornee = spot
		arc.Parent = spot
	end
end

-- Puts `ring` out.
function Rings.hide(ring: Ring)
	for _, arc in ring.arcs do
		arc.Visible = false
	end
end

-- Draws `ring` `done` of its life through, from 0 to 1, on its way to `radius` studs with a band of
-- `width`, turning `turn` degrees in all. Out of that time it is out.
function Rings.draw(ring: Ring, done: number, radius: number, width: number, turn: number)
	if done < 0 or done >= 1 then
		Rings.hide(ring)
		return
	end
	local grown = if done < BORN
		then BORN_SIZE + FIRST_SIZE * out(done / BORN)
		else BORN_SIZE + FIRST_SIZE + (1 - BORN_SIZE - FIRST_SIZE) * out(
			(done - BORN) / (1 - BORN)
		)
	local fat = 1 - (1 - THIN) * out((done - FAT_UNTIL) / THINS)
	for index, arc in ring.arcs do
		local look = ARCS[index]
		local gone = math.clamp((done - look.letsGo) / GOES, 0, 1)
		arc.Visible = gone < 1
		arc.Transparency = 0
		arc.Radius = radius * grown
		arc.InnerRadius = radius * grown - math.min(width * fat, radius * grown * MOST_BAND)
		arc.Angle = 360 * look.share * (1 - gone * gone)
		arc.CFrame = ring.lie * CFrame.Angles(0, 0, math.rad(360 * look.start + turn * done))
	end
end

-- Closes `ring` from `from` to `to` studs, `done` of its way through, from 0 to 1.
function Rings.close(ring: Ring, done: number, from: number, to: number, width: number)
	local radius = from + (to - from) * done * done
	local band = width * (CLOSING_FROM + (CLOSING_TO - CLOSING_FROM) * done)
	for index, arc in ring.arcs do
		local look = ARCS[index]
		arc.Visible = done > 0 and done < 1
		arc.Transparency = 0.9 - 0.9 * out(done * 2)
		arc.Radius = radius
		arc.InnerRadius = math.max(radius - band, 0.05)
		arc.Angle = 360 * look.share
		arc.CFrame = ring.lie * CFrame.Angles(0, 0, math.rad(360 * look.start - 120 * done))
	end
end

return Rings
