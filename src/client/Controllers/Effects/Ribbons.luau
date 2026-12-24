--!strict
-- Ribbons: a beam of light made of flat bands that face the camera, one over the other, from the widest to
-- the core, so that its edges look soft without a texture. Pillars, Omen, FallingStar and Auras draw with
-- it. It also says how to draw what stands farther than the engine shows a band.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WonderLooks = require(ReplicatedStorage.Shared.Config.WonderLooks)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)

type Look = WonderLooks.Ribbon
type Band = { beam: Beam, look: Look }

-- How the light goes from one end to the other: up from a beast that must be seen through it, the same all
-- along, or thinner and thinner behind a star.
export type Shape = "pillar" | "bolt" | "tail"

export type Stack = {
	-- What its bands hang from: whoever draws it may hang more from it.
	spot: Part,
	low: Attachment,
	high: Attachment,
	bands: { Band },
	shape: Shape,
	-- The width it was last drawn with, in times that of its look; 0 while it is out.
	width: number,
}

-- How many bands `Low` keeps: the last ones, the brightest.
local LOW_BANDS = 2
-- Up a pillar: where it has its whole light, where it starts to go, and how much of it there is at the
-- ground, where the beast is.
local FULL_FROM, FULL_TO, AT_GROUND = 0.05, 0.5, 0.35
-- A change of the width smaller than this is not seen.
local STEP = 0.01

local Ribbons = {}

-- How clear a band of `look` is along a stack of `shape`.
local function clearness(look: Look, shape: Shape): NumberSequence
	local clear = look.Clear
	if shape == "pillar" then
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1 - (1 - clear) * AT_GROUND),
			NumberSequenceKeypoint.new(FULL_FROM, clear),
			NumberSequenceKeypoint.new(FULL_TO, clear),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	return if shape == "tail" then NumberSequence.new(clear, 1) else NumberSequence.new(clear)
end

-- A part nobody sees nor touches, named `name`, for light to hang from.
function Ribbons.spot(name: string): Part
	local spot = Instance.new("Part")
	spot.Name = name
	spot.Size = Vector3.one
	spot.Transparency = 1
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.CastShadow = false
	return spot
end

-- A new stack of the bands of `looks` in a spot named `name`, out, without a parent.
function Ribbons.build(name: string, looks: { Look }, shape: Shape): Stack
	local spot = Ribbons.spot(name)
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Name, high.Name = "Low", "High"
	low.Parent, high.Parent = spot, spot
	local bands: { Band } = {}
	for index, look in looks do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.FaceCamera = true
		beam.Segments = 10
		beam.LightInfluence = 0
		beam.LightEmission = look.Glow
		beam.Color = ColorSequence.new(look.Color)
		beam.Transparency = clearness(look, shape)
		-- The core over the rest.
		beam.ZOffset = 0.05 * index
		beam.Enabled = false
		beam.Parent = spot
		table.insert(bands, { beam = beam, look = look })
	end
	return { spot = spot, low = low, high = high, bands = bands, shape = shape, width = 0 }
end

-- Draws `stack` from `from` to `to`, `width` times as wide as its look, with as much of it as `detail`
-- shows.
function Ribbons.draw(
	stack: Stack,
	from: Vector3,
	to: Vector3,
	width: number,
	detail: Creature.Detail
)
	stack.spot.CFrame = CFrame.new(from)
	stack.high.Position = to - from
	local first = if detail == "Low" then #stack.bands - LOW_BANDS + 1 else 1
	local changed = math.abs(width - stack.width) >= STEP * width
	stack.width = if changed then width else stack.width
	for index, band in stack.bands do
		local beam = band.beam
		if changed then
			beam.Width0 = band.look.Width * width
			beam.Width1 = if stack.shape == "tail" then 0 else beam.Width0
		end
		beam.Enabled = index >= first and width > 0
	end
end

-- Puts `stack` out.
function Ribbons.hide(stack: Stack)
	stack.width = 0
	for _, band in stack.bands do
		band.beam.Enabled = false
	end
end

-- How many times its width what is `distance` studs away takes, so that it is not a thread on a phone.
function Ribbons.growth(distance: number): number
	return math.min(1 + distance / WonderLooks.GrowStuds, WonderLooks.MaxGrowth)
end

-- Where to draw what is at `point` for `camera` to see it, and how many times its size: as it is up to
-- FarStuds, and beyond that at that distance and as much smaller. `from`, `point` without it, is what the
-- distance is measured to: all that goes together shrinks together.
function Ribbons.seen(point: Vector3, camera: Vector3?, from: Vector3?): (Vector3, number)
	if camera == nil then
		return point, 1
	end
	local distance = ((from or point) - camera).Magnitude
	if distance <= WonderLooks.FarStuds then
		return point, 1
	end
	local scale = WonderLooks.FarStuds / distance
	return camera + (point - camera) * scale, scale
end

return Ribbons
