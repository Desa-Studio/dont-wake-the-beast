--!strict
-- Blocks: the treadmill of a level without a model, or whose model has not come, in the look of that level
-- (Config/TreadmillLooks): a frame, two rails with a neon bar across them at the front, where the runner
-- faces, and the level's neon stripes. Its belt is Belt's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local SeenPart = require(script.Parent.SeenPart)

local RAIL_WIDTH = 0.4
local RAIL_LENGTH = 3
local BAR_THICKNESS = 0.4
-- A stripe wraps the frame across its width: this wide along it, this share of its height and this much
-- out of it on each side.
local STRIPE_WIDTH = 0.4
local STRIPE_SHARE = 0.5
local STRIPE_PROUD = 0.1

local Blocks = {}

local function neon(name: string, size: Vector3, at: CFrame, color: Color3): Part
	local part = SeenPart.new(name, size, at, color)
	part.Material = Enum.Material.Neon
	part.CastShadow = false
	return part
end

-- Returns the look of `level`; above the last one, that of the last.
function Blocks.lookOf(level: number): Looks.TreadmillLook
	return Looks.Levels[math.clamp(level, 0, #Looks.Levels - 1) + 1]
end

-- Builds the treadmill of `level` at `origin` in `parent`, without its belt.
function Blocks.build(level: number, origin: CFrame, parent: Instance)
	local look, frame = Blocks.lookOf(level), Looks.Body.FrameSize
	local front = -frame.Z / 2
	local parts =
		{ SeenPart.new("Frame", frame, origin * CFrame.new(0, frame.Y / 2, 0), look.Frame) }
	for _, side in { -1, 1 } do
		local size = Vector3.new(RAIL_WIDTH, look.RailHeight, RAIL_LENGTH)
		local x = side * (frame.X - RAIL_WIDTH) / 2
		local at = CFrame.new(x, frame.Y + look.RailHeight / 2, front + RAIL_LENGTH / 2)
		table.insert(parts, SeenPart.new("Rail", size, origin * at, look.Frame))
	end
	local bar = Vector3.new(frame.X, BAR_THICKNESS, BAR_THICKNESS)
	local barAt = CFrame.new(0, frame.Y + look.RailHeight, front + BAR_THICKNESS / 2)
	table.insert(parts, neon("Bar", bar, origin * barAt, look.Accent))
	for index = 1, look.Stripes do
		local size = Vector3.new(frame.X + 2 * STRIPE_PROUD, frame.Y * STRIPE_SHARE, STRIPE_WIDTH)
		local at = CFrame.new(0, frame.Y / 2, front + frame.Z * index / (look.Stripes + 1))
		table.insert(parts, neon("Stripe", size, origin * at, look.Accent))
	end
	for _, part in parts do
		part.Parent = parent
	end
end

return Blocks
