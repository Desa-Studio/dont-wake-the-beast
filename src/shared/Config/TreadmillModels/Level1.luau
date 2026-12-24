--!strict
-- TreadmillModels/Level1: Tortoise, the treadmill of level 1. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://107238593380819"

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
		"rbxassetid://129010642169808",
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
			"rbxassetid://129767574745042",
			TEXTURE,
			Vector3.new(5.4, 3.9, 4.2),
			Vector3.new(0, 7.95, -0.9)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.9, -2.1),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Flower",
		Mesh = mesh(
			"rbxassetid://96608958514099",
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
			"rbxassetid://112352947738827",
			TEXTURE,
			Vector3.new(4.8, 1.8, 0.3),
			Vector3.new(0, 8.4, 0.75)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.9, -2.1),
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
	Head = Vector3.new(-0.075, 8.325, 0.675),
})

return Level1
