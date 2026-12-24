--!strict
-- TreadmillModels/Level0: Pup, the treadmill of level 0. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://132615742484670"

local function mesh(
	id: string,
	texture: string,
	size: Vector3,
	offset: Vector3
): ModelMesh.ModelMesh
	return table.freeze({ MeshId = id, TextureId = texture, Size = size, Offset = offset })
end

local Body: { ModelMesh.ModelMesh } = {
	mesh("rbxassetid://82525760927234", TEXTURE, Vector3.new(9, 9, 13.8), Vector3.new(0, 4.5, 0)),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://137621166854577",
			TEXTURE,
			Vector3.new(7.2, 5.4, 5.7),
			Vector3.new(0, 7.8, -3.45)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6, -4.2),
		Motion = "rockZ",
		Amp = 3,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "EarL",
		Mesh = mesh(
			"rbxassetid://139070349660145",
			TEXTURE,
			Vector3.new(1.8, 4.2, 2.1),
			Vector3.new(-3.6, 7.8, -3.75)
		),
		Glow = false,
		Pivot = Vector3.new(-3, 9.6, -3.9),
		Motion = "rockZ",
		Amp = 9,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "EarR",
		Mesh = mesh(
			"rbxassetid://84968467169376",
			TEXTURE,
			Vector3.new(1.8, 4.2, 2.1),
			Vector3.new(3.6, 7.8, -3.75)
		),
		Glow = false,
		Pivot = Vector3.new(3, 9.6, -3.9),
		Motion = "rockZ",
		Amp = 9,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://118858117595455",
			TEXTURE,
			Vector3.new(2.7, 4.8, 1.2),
			Vector3.new(0.75, 4.2, -6.3)
		),
		Glow = false,
		Pivot = Vector3.new(0, 2.4, -6.3),
		Motion = "rockZ",
		Amp = 16,
		Speed = 2,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://96486385825093",
			TEXTURE,
			Vector3.new(5.4, 1.8, 0.3),
			Vector3.new(0, 8.1, -1.65)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6, -4.2),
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

local Level0: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Pup",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://110778429545582",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(255, 208, 112),
	Head = Vector3.new(-0.075, 8.025, -1.725),
})

return Level0
