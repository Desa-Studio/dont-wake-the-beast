--!strict
-- TreadmillModels/Level6: Scorpion, the treadmill of level 6. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://104406490236622"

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
		"rbxassetid://120863967988992",
		TEXTURE,
		Vector3.new(9, 9.6, 13.8),
		Vector3.new(0, 4.8, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://88779219911322",
			TEXTURE,
			Vector3.new(5.7, 5.1, 6.6),
			Vector3.new(0.45, 11.85, -3.6)
		),
		Glow = false,
		Pivot = Vector3.new(1.8, 9.45, -6),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.75,
		Phase = 0,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://130734362673351",
			"",
			Vector3.new(1.221, 2.861, 1.96),
			Vector3.new(-1.8, 11.62, -1.27)
		),
		Glow = true,
		Pivot = Vector3.new(1.8, 9.45, -6),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.75,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://74454950336842",
			TEXTURE,
			Vector3.new(6, 4.8, 4.2),
			Vector3.new(0, 7.5, -3)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.3, -3.9),
		Motion = "rockZ",
		Amp = 3,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://109540448543391",
			"",
			Vector3.new(3.621, 0.611, 1.21),
			Vector3.new(0, 9.305, -2.695)
		),
		Glow = true,
		Pivot = Vector3.new(0, 6.3, -3.9),
		Motion = "rockZ",
		Amp = 3,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "ClawL",
		Mesh = mesh(
			"rbxassetid://91870023491329",
			TEXTURE,
			Vector3.new(2.1, 2.7, 5.1),
			Vector3.new(-3.45, 1.95, 4.35)
		),
		Glow = false,
		Pivot = Vector3.new(-3.6, 1.5, 1.8),
		Motion = "rockY",
		Amp = 6,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "ClawL",
		Mesh = mesh(
			"rbxassetid://114834423308886",
			"",
			Vector3.new(0.76, 0.31, 0.9),
			Vector3.new(-3.53, 3.155, 2.4)
		),
		Glow = true,
		Pivot = Vector3.new(-3.6, 1.5, 1.8),
		Motion = "rockY",
		Amp = 6,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "ClawR",
		Mesh = mesh(
			"rbxassetid://128206171524569",
			TEXTURE,
			Vector3.new(2.1, 2.7, 5.1),
			Vector3.new(3.45, 1.95, 4.35)
		),
		Glow = false,
		Pivot = Vector3.new(3.6, 1.5, 1.8),
		Motion = "rockY",
		Amp = 6,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "ClawR",
		Mesh = mesh(
			"rbxassetid://106976981117777",
			"",
			Vector3.new(0.76, 0.31, 0.9),
			Vector3.new(3.53, 3.155, 2.4)
		),
		Glow = true,
		Pivot = Vector3.new(3.6, 1.5, 1.8),
		Motion = "rockY",
		Amp = 6,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://109303590101490",
			TEXTURE,
			Vector3.new(4.2, 1.8, 0.3),
			Vector3.new(0, 7.5, -1.35)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.3, -3.9),
		Motion = "rockZ",
		Amp = 3,
		Speed = 0.5,
		Phase = 0,
	},
}
for _, part in Moving do
	table.freeze(part)
end
table.freeze(Moving)

local Level6: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Scorpion",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://118863872525914",
		Tile = 3,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(160, 255, 64),
	Head = Vector3.new(0, 7.5, -1.35),
})

return Level6
