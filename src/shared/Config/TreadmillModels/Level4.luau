--!strict
-- TreadmillModels/Level4: Owl, the treadmill of level 4. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://73688433334679"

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
		"rbxassetid://83818776245311",
		TEXTURE,
		Vector3.new(9, 10.5, 13.8),
		Vector3.new(0, 5.25, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://131050798918378",
		"",
		Vector3.new(5.421, 2.111, 0.621),
		Vector3.new(0, 8.255, -6.3)
	),
}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://91348893756994",
			TEXTURE,
			Vector3.new(8.4, 6.9, 5.4),
			Vector3.new(0, 10.35, -3.3)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.2, -3.9),
		Motion = "rockZ",
		Amp = 5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://134329994379997",
			"",
			Vector3.new(6.021, 3.91, 4.521),
			Vector3.new(0, 9.155, -3.75)
		),
		Glow = true,
		Pivot = Vector3.new(0, 7.2, -3.9),
		Motion = "rockZ",
		Amp = 5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "WingL",
		Mesh = mesh(
			"rbxassetid://109957770042220",
			TEXTURE,
			Vector3.new(1.5, 6.3, 8.1),
			Vector3.new(-3.75, 4.05, 0.45)
		),
		Glow = false,
		Pivot = Vector3.new(-3.75, 1.2, -1.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "WingL",
		Mesh = mesh(
			"rbxassetid://80900619235445",
			"",
			Vector3.new(1.521, 3.01, 5.4),
			Vector3.new(-3.75, 2.395, 1.35)
		),
		Glow = true,
		Pivot = Vector3.new(-3.75, 1.2, -1.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "WingR",
		Mesh = mesh(
			"rbxassetid://134154669721620",
			TEXTURE,
			Vector3.new(1.5, 6.3, 8.1),
			Vector3.new(3.75, 4.05, 0.45)
		),
		Glow = false,
		Pivot = Vector3.new(3.75, 1.2, -1.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "WingR",
		Mesh = mesh(
			"rbxassetid://137636482388337",
			"",
			Vector3.new(1.521, 3.01, 5.4),
			Vector3.new(3.75, 2.395, 1.35)
		),
		Glow = true,
		Pivot = Vector3.new(3.75, 1.2, -1.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://94498655466499",
			TEXTURE,
			Vector3.new(6, 2.4, 0.3),
			Vector3.new(0, 9, -1.35)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.2, -3.9),
		Motion = "rockZ",
		Amp = 5,
		Speed = 0.5,
		Phase = 0,
	},
}
for _, part in Moving do
	table.freeze(part)
end
table.freeze(Moving)

local Level4: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Owl",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://127830468190915",
		Tile = 3.45,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(255, 200, 48),
	Head = Vector3.new(0, 9, -1.35),
})

return Level4
