--!strict
-- SeenPart: a block of a treadmill that is only seen: anchored, and out of the way of physics, touches and
-- raycasts, the camera's too.

local SeenPart = {}

-- Returns a smooth block named `name`, without a parent.
function SeenPart.new(name: string, size: Vector3, at: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.CFrame = at
	part.Color = color
	return part
end

return SeenPart
