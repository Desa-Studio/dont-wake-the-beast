--!strict
-- MeshParts: the part of each mesh of a model that a client draws, such as a treadmill or a cart. Making
-- one yields, and a mesh that is not there yet is asked for again.
local ModelMesh = require(script.Parent.Parent.Types.ModelMesh)

type ModelMesh = ModelMesh.ModelMesh

-- How many times a mesh is asked for, and how long after a failure, in seconds: each wait is longer.
local TRIES = 4
local RETRY_SECONDS = 3
local WHITE = Color3.new(1, 1, 1)
-- What glows is neon in the colours of its mesh, dimmed: at full it burns to white.
local GLOW_COLOR = Color3.new(0.78, 0.78, 0.78)

local MeshParts = {}

-- Returns the part of `mesh`, named `name` and without a parent, placed as if the origin of its model
-- were the world's. It is only seen: anchored and out of the way of physics, touches and raycasts. It
-- yields, and throws when the mesh cannot be had.
function MeshParts.make(
	make: (meshId: string) -> BasePart,
	name: string,
	mesh: ModelMesh,
	glow: boolean
): BasePart
	local part = make(mesh.MeshId)
	part.Name = name
	part.Size = mesh.Size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = not glow
	part.Material = if glow then Enum.Material.Neon else Enum.Material.Plastic
	part.Color = if glow then GLOW_COLOR else WHITE
	if not glow and mesh.TextureId ~= "" and part:IsA("MeshPart") then
		part.TextureID = mesh.TextureId
	end
	part.CFrame = CFrame.new(mesh.Offset)
	return part
end

-- Returns what `build` makes, asked for again while it throws, or nil when it always did. `onFailure`
-- hears of the first failure only. It yields.
function MeshParts.obtain<T>(build: () -> T, onFailure: (failure: string) -> ()): T?
	for try = 1, TRIES do
		local ok, made: any = pcall(build)
		if ok then
			return made
		elseif try == 1 then
			onFailure(tostring(made))
		end
		if try < TRIES then
			task.wait(RETRY_SECONDS * try)
		end
	end
	return nil
end

return MeshParts
