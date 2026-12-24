--!strict
-- TreadmillModels/Level3: Ram, the treadmill of level 3. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://125829609708333"

local function mesh(
	id: string,
	texture: string,
	size: Vector3,
	offset: Vector3
): ModelMesh.ModelMesh
	return table.freeze({ MeshId = id, TextureId = texture, Size = size, Offset = offset })
end

local Body: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://123046006309822",
		TEXTURE,
		Vector3.new(9, 9.3, 13.8),
		Vector3.new(0, 4.65, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Bell",
		Mesh = mesh(
			"rbxassetid://98362215152838",
			TEXTURE,
			Vector3.new(1.8, 1.5, 1.2),
			Vector3.new(0, 5.25, -1.5)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.15, -2.1),
		Motion = "rockZ",
		Amp = 16,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://106468970260632",
			TEXTURE,
			Vector3.new(9, 6.3, 4.5),
			Vector3.new(0, 8.55, -2.55)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.9, -3.6),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://94812384689387",
			TEXTURE,
			Vector3.new(4.2, 1.8, 0.3),
			Vector3.new(0, 8.4, -1.35)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.9, -3.6),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
}
for _, part in Moving do
	table.freeze(part)
end
table.freeze(Moving)

local Level3: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Ram",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://102912233675887",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(255, 200, 48),
	Head = Vector3.new(0, 8.388, -1.35),
})

return Level3
