--!strict
-- TreadmillModels/Level1: Tortoise, the treadmill of level 1. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://72321766590454"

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
		"rbxassetid://117842563687067",
		TEXTURE,
		Vector3.new(9, 10.5, 13.8),
		Vector3.new(0, 5.25, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://87494756668181",
			TEXTURE,
			Vector3.new(5.4, 3.9, 4.2),
			Vector3.new(0, 8.55, -1.2)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.5, -2.4),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Flower",
		Mesh = mesh(
			"rbxassetid://135157935840208",
			TEXTURE,
			Vector3.new(3, 3, 1.2),
			Vector3.new(0, 11.7, -3.9)
		),
		Glow = false,
		Pivot = Vector3.new(0, 10.2, -3.9),
		Motion = "rockZ",
		Amp = 12,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://90035833402644",
			TEXTURE,
			Vector3.new(4.8, 1.8, 0.3),
			Vector3.new(0, 9, 0.45)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.5, -2.4),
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

local Level1: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Tortoise",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://126284167240172",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(160, 255, 64),
	Head = Vector3.new(0, 9, 0.45),
})

return Level1
