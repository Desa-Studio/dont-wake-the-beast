--!strict
-- FreeRoom: how much room there is beside something, which the engine knows from what is solid in the world.
local Workspace = game:GetService("Workspace")

local params = RaycastParams.new()
params.RespectCanCollide = true

local FreeRoom = {}

-- How many studs a box of `size` goes from `from` along `way`, no farther than its length, before something
-- solid stops it. What it already touches there does not count: the player it starts at is one.
function FreeRoom.of(from: CFrame, size: Vector3, way: Vector3): number
	local hit = Workspace:Blockcast(from, size, way, params)
	return if hit then hit.Distance else way.Magnitude
end

return FreeRoom
