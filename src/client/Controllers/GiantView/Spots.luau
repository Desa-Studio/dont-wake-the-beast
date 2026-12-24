--!strict
-- Spots: the six lights where a giant is calmed (Config/Giant.Places): a ring on the ground and a beam that
-- stands on it, wider the farther the camera is, so that it is made out from the plaza. The one that the
-- player calms it from turns to another colour. Made once, and moved to each giant.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Giant = require(ReplicatedStorage.Shared.Config.Giant)
local GiantLooks = require(ReplicatedStorage.Shared.Config.GiantLooks)
local Blocks = require(script.Parent.Blocks)

local LOOK = GiantLooks.Spots
local COUNT = 6
-- The ring lies this far over the ground.
local LIFT = 0.25
-- As near as this the beam is thin air: nobody plays inside a fog.
local NEAR, NEAR_FADE = 24, 0.88
-- A cylinder lies along X: this stands it up.
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

type Spot = { read ring: CylinderHandleAdornment, read beam: Part, at: Vector3 }

local Spots = {}

local folder: Folder? = nil
local home: Instance? = nil
local spots: { Spot } = {}
local shown: string? = nil

-- Makes the lights, out of sight, for `parent`.
function Spots.mount(parent: Instance)
	local made = Instance.new("Folder")
	made.Name = "GiantSpots"
	local anchor = Blocks.unseen("Ground", Vector3.one, made)
	anchor.CFrame = CFrame.identity
	for index = 1, COUNT do
		local ring = Instance.new("CylinderHandleAdornment")
		ring.Name = `Ring{index}`
		ring.Adornee = anchor
		ring.Height = 0.4
		ring.Radius = Giant.SpotRadius
		ring.InnerRadius = Giant.SpotRadius - LOOK.Ring
		ring.Color3 = LOOK.Color
		ring.Transparency = LOOK.RingFade
		ring.Parent = anchor
		local beam = Blocks.part(`Beam{index}`, Vector3.one, LOOK.Color, made)
		beam.Shape = Enum.PartType.Cylinder
		beam.Material = Enum.Material.Neon
		beam.Transparency = LOOK.Fade
		table.insert(spots, { ring = ring, beam = beam, at = Vector3.zero })
	end
	folder, home = made, parent
end

function Spots.clear()
	if folder then
		folder:Destroy()
	end
	table.clear(spots)
	folder, home, shown = nil, nil, nil
end

-- Takes the lights away until the next giant.
function Spots.hide()
	if folder and shown then
		folder.Parent = nil
		shown = nil
	end
end

-- Shows the lights of the giant `name` at `elapsed` seconds, for a camera at `camera`; `held` is where the
-- player calms it from, if they do. `isStill` keeps them from breathing.
function Spots.show(
	name: string,
	camera: Vector3,
	held: Vector3?,
	elapsed: number,
	isStill: boolean
)
	if folder == nil then
		return
	end
	if shown ~= name then
		shown = name
		for index, spot in spots do
			local place = Giant.Places[name].Spots[index]
			spot.at = Vector3.new(place.X, LIFT, place.Y)
			spot.ring.CFrame = CFrame.new(spot.at) * CFrame.Angles(math.pi / 2, 0, 0)
		end
		folder.Parent = home
	end
	local swell = if isStill
		then 0
		else 0.5 + 0.5 * math.sin(elapsed * 2 * math.pi / LOOK.BreatheSeconds)
	for _, spot in spots do
		local isHeld = held ~= nil and (held - spot.at).Magnitude <= Giant.SpotRadius + 3
		local color = if isHeld then LOOK.Held else LOOK.Color
		spot.ring.Color3, spot.beam.Color = color, color
		spot.ring.InnerRadius = Giant.SpotRadius - LOOK.Ring * (1 + swell)
		local away = (camera - spot.at).Magnitude
		local wide = math.clamp(away * LOOK.Slim, LOOK.Wide.Min, LOOK.Wide.Max)
		spot.beam.Size = Vector3.new(LOOK.Tall, wide, wide)
		spot.beam.CFrame = CFrame.new(spot.at + Vector3.new(0, LOOK.Tall / 2, 0)) * UPRIGHT
		spot.beam.Transparency = if away < NEAR then NEAR_FADE else LOOK.Fade + 0.12 * swell
	end
end

return Spots
