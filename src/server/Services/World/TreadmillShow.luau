--!strict
-- TreadmillShow: what every client sees of the treadmill on each plot. In the plot's model, a
-- Model `Treadmill` of anchored blocks in the look of its owner's level (Config/TreadmillLooks):
-- a frame, the belt on it, two rails with a neon bar across their front and the level's neon
-- stripes round the frame, all inside the rectangle of WorldLayout; and the attributes `Level` and
-- `TrainingUserId`, which TreadmillView follows to run the belt and the runner. World tells it what
-- to show, only when something changes (guide, "Red y autoridad", 9).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

type Point = WorldLayout.Point

-- What a plot with an owner shows: the level of the owner's treadmill and, while they train,
-- their UserId.
export type View = { read level: number, read trainingUserId: number? }

-- One plot's treadmill: its model, its rectangle and the level its pieces show.
type Shown = { model: Model, center: Point, size: Point, level: number? }

local MODEL_NAME = "Treadmill"
-- The frame stands this far inside the rectangle on every side, so the stripes round it still
-- fit in the rectangle.
local FRAME_INSET = 0.1
local FRAME_HEIGHT = 0.6
-- The belt lies on the frame, this far in from its long sides and from its ends.
local BELT_INSET = Vector3.new(0.7, 0, 0.4)
local BELT_THICKNESS = 0.2
-- The rails stand on the frame at the front end, the plaza's side, where the runner faces.
local RAIL_WIDTH = 0.4
local RAIL_LENGTH = 3
local BAR_THICKNESS = 0.4
-- A stripe wraps the frame across its width, this wide along it and this share of its height.
local STRIPE_WIDTH = 0.4
local STRIPE_SHARE = 0.5

local TreadmillShow = {}

local shown: { [number]: Shown } = {}

-- An anchored block named `name` of `size` around `position`, which nothing hits or touches and
-- which carts go through.
local function block(name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CollisionGroup = WorldConfig.FurnitureGroup
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.Position = position
	part.Color = color
	return part
end

-- The same block in neon `color`, which only shows: nothing bumps into it.
local function neon(name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = block(name, size, position, color)
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	return part
end

-- The frame and the belt on it, which the runner stands on.
local function buildBase(plot: Shown, look: Looks.TreadmillLook): { Part }
	local c, s = plot.center, plot.size
	local frameSize = Vector3.new(s.x - 2 * FRAME_INSET, FRAME_HEIGHT, s.z - 2 * FRAME_INSET)
	local frame = block("Frame", frameSize, Vector3.new(c.x, FRAME_HEIGHT / 2, c.z), look.Frame)
	local beltSize =
		Vector3.new(frameSize.X - 2 * BELT_INSET.X, BELT_THICKNESS, frameSize.Z - 2 * BELT_INSET.Z)
	local beltAt = Vector3.new(c.x, FRAME_HEIGHT + BELT_THICKNESS / 2, c.z)
	return { frame, block("Belt", beltSize, beltAt, Looks.BeltColor) }
end

-- The two rails at the front end and the neon bar across their tops.
local function buildRails(plot: Shown, look: Looks.TreadmillLook): { Part }
	local c, s = plot.center, plot.size
	local front = c.z - s.z / 2 + FRAME_INSET
	local side = s.x / 2 - FRAME_INSET - RAIL_WIDTH / 2
	local railSize = Vector3.new(RAIL_WIDTH, look.RailHeight, RAIL_LENGTH)
	local railY = FRAME_HEIGHT + look.RailHeight / 2
	local parts = {}
	for _, x in { c.x - side, c.x + side } do
		local at = Vector3.new(x, railY, front + RAIL_LENGTH / 2)
		table.insert(parts, block("Rail", railSize, at, look.Frame))
	end
	local barSize = Vector3.new(s.x - 2 * FRAME_INSET, BAR_THICKNESS, BAR_THICKNESS)
	local barAt = Vector3.new(c.x, FRAME_HEIGHT + look.RailHeight, front + BAR_THICKNESS / 2)
	table.insert(parts, neon("Bar", barSize, barAt, look.Accent))
	return parts
end

-- The level's neon stripes, spread evenly along the frame.
local function buildStripes(plot: Shown, look: Looks.TreadmillLook): { Part }
	local c, s = plot.center, plot.size
	local size = Vector3.new(s.x, FRAME_HEIGHT * STRIPE_SHARE, STRIPE_WIDTH)
	local parts = {}
	for at = 1, look.Stripes do
		local z = c.z - s.z / 2 + s.z * at / (look.Stripes + 1)
		local position = Vector3.new(c.x, FRAME_HEIGHT / 2, z)
		table.insert(parts, neon("Stripe", size, position, look.Accent))
	end
	return parts
end

-- Builds the pieces of `level` in place of the ones the treadmill had.
local function build(plot: Shown, level: number)
	plot.model:ClearAllChildren()
	local look = Looks.Levels[math.clamp(level, 0, #Looks.Levels - 1) + 1]
	for _, pieces in { buildBase(plot, look), buildRails(plot, look), buildStripes(plot, look) } do
		for _, piece in pieces do
			piece.Parent = plot.model
		end
	end
	plot.level = level
end

-- Builds, in the model of plot `index` as the map builds it, the treadmill of a free plot.
function TreadmillShow.plot(index: number, model: Model)
	local layout = WorldLayout.plot(index)
	local treadmill = Instance.new("Model")
	treadmill.Name = MODEL_NAME
	local plot: Shown = {
		model = treadmill,
		center = layout.treadmill,
		size = layout.treadmillSize,
		level = nil,
	}
	shown[index] = plot
	TreadmillShow.write(index, nil)
	treadmill.Parent = model
end

-- Whether the map built plot `index`, so there is a treadmill to show.
function TreadmillShow.has(index: number): boolean
	return shown[index] ~= nil
end

-- Shows `view` on the treadmill of plot `index`, or a free plot's with nil: level 0 and nobody
-- training. Builds the pieces again only when the level changes. Does nothing for a plot the map
-- has not built.
function TreadmillShow.write(index: number, view: View?)
	local plot = shown[index]
	if plot == nil then
		return
	end
	local level = if view then view.level else 0
	if plot.level ~= level then
		build(plot, level)
	end
	plot.model:SetAttribute("Level", level)
	plot.model:SetAttribute("TrainingUserId", if view then view.trainingUserId else nil)
end

return TreadmillShow
