--!strict
-- TreadmillShow: the treadmill of each plot as the server has it: in the plot's model, a Model `Treadmill`
-- with the solid body of Config/TreadmillLooks, a low frame and the belt on it, in the colour of its
-- owner's level, and the attributes `Level` and `TrainingUserId`. TreadmillView draws the beast over it
-- (decision D09 of spec 005). World tells it what to show, only when something changes (guide, "Red y
-- autoridad", 9).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
local WorldConfig = require(ReplicatedStorage.Shared.Config.World)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

-- What a plot with an owner shows: the level of the owner's treadmill and, while they train,
-- their UserId.
export type View = { read level: number, read trainingUserId: number? }

-- One plot's treadmill: its model and the part that takes the colour of its level.
type Shown = { read model: Model, read frame: BasePart }

local MODEL_NAME = "Treadmill"

local TreadmillShow = {}

local shown: { [number]: Shown } = {}

-- An anchored block named `name` that stands on the ground with its middle at `x` and `z`. Nothing hits
-- or touches it but who stands on it, and carts go through it.
local function solid(name: string, size: Vector3, x: number, z: number, color: Color3): Part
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
	part.Position = Vector3.new(x, size.Y / 2, z)
	part.Color = color
	return part
end

-- Builds, in the model of plot `index` as the map builds it, the treadmill of a free plot.
function TreadmillShow.plot(index: number, model: Model)
	local at, body = WorldLayout.plot(index).treadmill, Looks.Body
	local treadmill = Instance.new("Model")
	treadmill.Name = MODEL_NAME
	local frame = solid("Frame", body.FrameSize, at.x, at.z, Looks.Levels[1].Frame)
	frame.Parent = treadmill
	solid("Belt", body.BeltSize, at.x, at.z + body.BeltShift, Looks.BeltColor).Parent = treadmill
	shown[index] = { model = treadmill, frame = frame }
	TreadmillShow.write(index, nil)
	treadmill.Parent = model
end

-- Whether the map built plot `index`, so there is a treadmill to show.
function TreadmillShow.has(index: number): boolean
	return shown[index] ~= nil
end

-- Shows `view` on the treadmill of plot `index`, or a free plot's with nil: level 0 and nobody
-- training. Above the last level, it wears the colour of the last. Does nothing for a plot the map has
-- not built.
function TreadmillShow.write(index: number, view: View?)
	local plot = shown[index]
	if plot == nil then
		return
	end
	local level = if view then view.level else 0
	plot.frame.Color = Looks.Levels[math.clamp(level, 0, #Looks.Levels - 1) + 1].Frame
	plot.model:SetAttribute("Level", level)
	plot.model:SetAttribute("TrainingUserId", if view then view.trainingUserId else nil)
end

return TreadmillShow
