--!strict
-- TreadmillModels/Level2: Gator, the treadmill of level 2. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://114106912650135"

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
		"rbxassetid://81213121995552",
		TEXTURE,
		Vector3.new(9, 11.1, 13.8),
		Vector3.new(0, 5.55, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Jaw",
		Mesh = mesh(
			"rbxassetid://105040973084872",
			TEXTURE,
			Vector3.new(6.6, 5.7, 7.2),
			Vector3.new(0, 8.55, -2.7)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.2, -5.7),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://100745763073041",
			TEXTURE,
			Vector3.new(2.1, 4.8, 1.2),
			Vector3.new(-3.45, 6, -6.3)
		),
		Glow = false,
		Pivot = Vector3.new(-3.75, 3.6, -6.45),
		Motion = "rockZ",
		Amp = 7,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://116755922860415",
			TEXTURE,
			Vector3.new(5.4, 1.8, 0.3),
			Vector3.new(0, 10.2, -2.25)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.2, -5.7),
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

local Level2: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Gator",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://92933702341546",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(160, 255, 64),
	Head = Vector3.new(-0.075, 10.125, -2.325),
})

return Level2
