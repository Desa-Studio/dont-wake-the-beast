--!strict
-- TreadmillModels/Level5: Mammoth, the treadmill of level 5. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://119709670288040"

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
		"rbxassetid://113255300408189",
		TEXTURE,
		Vector3.new(9, 11.1, 13.8),
		Vector3.new(0, 5.55, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://105300747265887",
		"",
		Vector3.new(9.021, 10.511, 13.06),
		Vector3.new(0, 5.855, -0.38)
	),
}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://130255984941082",
			TEXTURE,
			Vector3.new(9, 8.1, 4.2),
			Vector3.new(0, 10.65, -3.6)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.5, -4.2),
		Motion = "rockZ",
		Amp = 2.5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://114623319703215",
			"",
			Vector3.new(6.9, 6.021, 1.96),
			Vector3.new(0, 11.7, -4.43)
		),
		Glow = true,
		Pivot = Vector3.new(0, 7.5, -4.2),
		Motion = "rockZ",
		Amp = 2.5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Trunk",
		Mesh = mesh(
			"rbxassetid://75499652384016",
			TEXTURE,
			Vector3.new(2.7, 3.3, 3),
			Vector3.new(-0.15, 8.55, -1.2)
		),
		Glow = false,
		Pivot = Vector3.new(0, 8.1, -1.8),
		Motion = "rockZ",
		Amp = 9,
		Speed = 0.75,
		Phase = 0,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://99785459873568",
			TEXTURE,
			Vector3.new(1.2, 3.6, 0.6),
			Vector3.new(0.3, 2.7, -6.6)
		),
		Glow = false,
		Pivot = Vector3.new(0, 4.2, -6.75),
		Motion = "rockZ",
		Amp = 14,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://101036816540220",
			TEXTURE,
			Vector3.new(5.4, 1.8, 0.3),
			Vector3.new(0, 9.6, -1.35)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.5, -4.2),
		Motion = "rockZ",
		Amp = 2.5,
		Speed = 0.5,
		Phase = 0,
	},
}
for _, part in Moving do
	table.freeze(part)
end
table.freeze(Moving)

local Level5: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Mammoth",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://77826828497027",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(64, 232, 255),
	Head = Vector3.new(0, 9.6, -1.35),
})

return Level5
