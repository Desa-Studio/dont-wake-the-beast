--!strict
-- Stage: where the looks are seen: a floor that can be dark or white, trees for scale and a beast asleep.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)

local Stage = {}

local FLOORS = {
	Dark = { Color3.fromRGB(74, 104, 72), Color3.fromRGB(64, 92, 64) },
	Light = { Color3.fromRGB(232, 240, 250), Color3.fromRGB(214, 226, 242) },
	Meadow = { Color3.fromRGB(112, 190, 84), Color3.fromRGB(100, 176, 76) },
}

local function part(name: string, size: Vector3, at: CFrame, color: Color3, parent: Instance): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.Size = size
	made.CFrame = at
	made.Color = color
	made.Material = Enum.Material.SmoothPlastic
	made.TopSurface = Enum.SurfaceType.Smooth
	made.Parent = parent
	return made
end

function Stage.build()
	local folder = Instance.new("Folder")
	folder.Name = "Stage"
	for x = -6, 6 do
		for z = -14, 14 do
			local tile = part(
				"Tile",
				Vector3.new(50, 4, 50),
				CFrame.new(x * 50, -2, z * 50),
				Color3.new(),
				folder
			)
			tile.CastShadow = false
			tile:SetAttribute("Odd", (x + z) % 2 ~= 0)
		end
	end
	local random = Random.new(3)
	for index = 1, 60 do
		local side = if index % 2 == 0 then 1 else -1
		local x, z = side * random:NextNumber(55, 260), random:NextNumber(-650, 60)
		local tall = random:NextNumber(14, 26)
		part(
			"Trunk",
			Vector3.new(3, tall, 3),
			CFrame.new(x, tall / 2, z),
			Color3.fromRGB(96, 70, 52),
			folder
		)
		part(
			"Crown",
			Vector3.new(14, 12, 14),
			CFrame.new(x, tall + 4, z),
			Color3.fromRGB(58, 120, 74),
			folder
		)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, 40)
	spawn.Transparency = 1
	spawn.Parent = folder
	folder.Parent = workspace
	Stage.floor("Dark")
end

function Stage.floor(name: string)
	local colors = (FLOORS :: any)[name]
	-- They are looked for: `execute_luau` has a copy of this module that did not make them.
	for _, tile in (workspace :: any).Stage:GetChildren() do
		if tile.Name == "Tile" then
			tile.Color = if tile:GetAttribute("Odd") then colors[2] else colors[1]
		end
	end
end

-- A beast of blocks asleep at `at`, in the colour of the mutation that `look` names.
function Stage.beast(at: CFrame, look: string): Model
	local model = Instance.new("Model")
	local accent: Color3? = nil
	for name, mutation in BeastLook.Mutations do
		if
			look:find(name)
			or ((look:find("Birth") or look == "Trial") and name == "Crystal")
			or (look == "Strike" and name == "Shadow")
		then
			accent = mutation.Accent
		end
	end
	for _, block in BeastLook.Blocks do
		local low = Vector3.new(0, 1.1, 0)
		local made =
			part(block.Name, block.Size * 1.4, at + low + block.Offset * 1.4, block.Color, model)
		made.Color = if accent then block.Color:Lerp(accent, 0.8) else block.Color
	end
	model.Parent = workspace
	return model
end

return Stage
