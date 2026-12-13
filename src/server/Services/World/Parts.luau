--!strict
-- Parts: the anchored blocks World/Map and World/Strips build the map of: a slab of ground and a
-- flat mark on it that nothing bumps into.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

type Point = WorldLayout.Point

local Parts = {}

-- How thick the ground is, and a mark on it.
Parts.GROUND_THICKNESS = 1
Parts.MARK_THICKNESS = 0.2

-- A flat anchored part of `size` around `center`, with its top at `top`.
function Parts.slab(name: string, center: Point, size: Point, top: number, thickness: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = Vector3.new(size.x, thickness, size.z)
	part.Position = Vector3.new(center.x, top - thickness / 2, center.z)
	return part
end

-- A flat mark on the ground that nothing bumps into, hits or touches.
function Parts.flatMark(name: string, zone: WorldLayout.Zone, color: Color3): Part
	local thickness = Parts.MARK_THICKNESS
	local part = Parts.slab(name, zone.center, zone.size, thickness, thickness)
	part.Color = color
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

return Parts
