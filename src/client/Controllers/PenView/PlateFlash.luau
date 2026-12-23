--!strict
-- PlateFlash: the flash over the player's own collect plate when a collect takes the coins of the
-- pen: a golden glow that grows and fades, and a burst of sparks. One flash, made once and
-- played again each time. With less detail the same shape shows without its halo and its sparks
-- (decision D98).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Creature = require(ReplicatedStorage.Shared.Types.Creature)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

-- The glow, its sparks, how long it has left and the size of the plate it plays over.
type Flash = { glow: Part, sparks: ParticleEmitter, left: number, plate: Vector2 }

local COLOR = Color3.fromRGB(255, 210, 60)
local SECONDS = 0.6
-- How much the glow grows while it fades, how thick it is and how high it starts.
local GROW = 0.6
local THICKNESS = 0.3
local START_TRANSPARENCY = 0.15
local SPARKS = 24

local PlateFlash = {}

local flash: Flash? = nil
-- What the settings asked for, maybe before `mount`.
local detail: Creature.Detail = "High"

-- Gives `current` the look of the detail of now. Out of the glow, the sparks that fly are gone too.
local function dress(current: Flash)
	local isLow = detail == "Low"
	current.glow.Material = if isLow then Enum.Material.SmoothPlastic else Enum.Material.Neon
	current.sparks.Parent = if isLow then nil else current.glow
end

local function buildSparks(): ParticleEmitter
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Enabled = false
	sparks.Color = ColorSequence.new(COLOR)
	sparks.LightEmission = 1
	sparks.Lifetime = NumberRange.new(0.4, 0.8)
	sparks.Speed = NumberRange.new(8, 14)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.Acceleration = Vector3.new(0, -20, 0)
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.EmissionDirection = Enum.NormalId.Top
	return sparks
end

-- Makes the flash, hidden, under `parent`; `trove` owns it.
function PlateFlash.mount(parent: Instance, trove: Packages.Trove)
	local glow = Instance.new("Part")
	glow.Name = "PlateFlash"
	glow.Color = COLOR
	glow.Transparency = 1
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanTouch = false
	glow.CanQuery = false
	glow.CastShadow = false
	glow.Size = Vector3.one
	local sparks = buildSparks()
	trove:Add(glow)
	trove:Add(sparks)
	local made: Flash = { glow = glow, sparks = sparks, left = 0, plate = Vector2.one }
	dress(made)
	glow.Parent = parent
	flash = made
end

-- Plays the flash over `plate` from the start.
function PlateFlash.play(plate: WorldLayout.Zone)
	local current = flash
	if current == nil then
		return
	end
	current.left = SECONDS
	current.glow.CFrame = CFrame.new(plate.center.x, THICKNESS / 2, plate.center.z)
	current.plate = Vector2.new(plate.size.x, plate.size.z)
	current.glow.Size = Vector3.new(plate.size.x, THICKNESS, plate.size.z)
	current.glow.Transparency = START_TRANSPARENCY
	if detail == "High" then
		current.sparks:Emit(SPARKS)
	end
end

-- Grows and fades the flash on by `seconds`, hidden once it is over.
function PlateFlash.step(seconds: number)
	local current = flash
	if current == nil or current.left <= 0 then
		return
	end
	current.left = math.max(0, current.left - seconds)
	local done = 1 - current.left / SECONDS
	local size = current.plate * (1 + GROW * done)
	current.glow.Size = Vector3.new(size.X, THICKNESS, size.Y)
	current.glow.Transparency = START_TRANSPARENCY + (1 - START_TRANSPARENCY) * done
end

-- How much of the flash shows from now on, of the one that plays too.
function PlateFlash.setDetail(wanted: Creature.Detail)
	detail = wanted
	if flash then
		dress(flash)
	end
end

return PlateFlash
