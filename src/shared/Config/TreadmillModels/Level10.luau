--!strict
-- TreadmillModels/Level10: Dragon, the treadmill of level 10. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://102182538988170"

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
		"rbxassetid://105858616107801",
		TEXTURE,
		Vector3.new(9, 11.7, 13.8),
		Vector3.new(0, 5.85, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://121523264764574",
		"",
		Vector3.new(6.921, 9.911, 10.821),
		Vector3.new(0.45, 5.855, -1.5)
	),
}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://133832429907210",
			TEXTURE,
			Vector3.new(6.6, 6.3, 5.7),
			Vector3.new(0, 11.25, -1.95)
		),
		Glow = false,
		Pivot = Vector3.new(0, 9, -3.9),
		Motion = "rockZ",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://82201497004936",
			"",
			Vector3.new(1.221, 1.81, 1.06),
			Vector3.new(0, 12.905, -3.38)
		),
		Glow = true,
		Pivot = Vector3.new(0, 9, -3.9),
		Motion = "rockZ",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "WingL",
		Mesh = mesh(
			"rbxassetid://90016149071217",
			TEXTURE,
			Vector3.new(3.3, 6.9, 1.8),
			Vector3.new(-2.85, 11.55, -5.7)
		),
		Glow = false,
		Pivot = Vector3.new(-1.5, 6.3, -5.4),
		Motion = "rockY",
		Amp = 10,
		Speed = 0.75,
		Phase = 0,
	},
	{
		Name = "WingL",
		Mesh = mesh(
			"rbxassetid://138887143907138",
			"",
			Vector3.new(3.021, 6.621, 1.521),
			Vector3.new(-3, 11.4, -5.85)
		),
		Glow = true,
		Pivot = Vector3.new(-1.5, 6.3, -5.4),
		Motion = "rockY",
		Amp = 10,
		Speed = 0.75,
		Phase = 0,
	},
	{
		Name = "WingR",
		Mesh = mesh(
			"rbxassetid://71308636300558",
			TEXTURE,
			Vector3.new(3.3, 6.9, 1.8),
			Vector3.new(2.85, 11.55, -5.7)
		),
		Glow = false,
		Pivot = Vector3.new(1.5, 6.3, -5.4),
		Motion = "rockY",
		Amp = 10,
		Speed = 0.75,
		Phase = 0.5,
	},
	{
		Name = "WingR",
		Mesh = mesh(
			"rbxassetid://137257169338409",
			"",
			Vector3.new(3.021, 6.621, 1.521),
			Vector3.new(3, 11.4, -5.85)
		),
		Glow = true,
		Pivot = Vector3.new(1.5, 6.3, -5.4),
		Motion = "rockY",
		Amp = 10,
		Speed = 0.75,
		Phase = 0.5,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://136755118184094",
			TEXTURE,
			Vector3.new(1.8, 2.4, 1.8),
			Vector3.new(3.6, 4.8, 5.4)
		),
		Glow = false,
		Pivot = Vector3.new(3.6, 3.9, 5.55),
		Motion = "rockZ",
		Amp = 12,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://125857232293019",
			"",
			Vector3.new(1.821, 2.421, 1.821),
			Vector3.new(3.6, 4.8, 5.4)
		),
		Glow = true,
		Pivot = Vector3.new(3.6, 3.9, 5.55),
		Motion = "rockZ",
		Amp = 12,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Orb",
		Mesh = mesh(
			"rbxassetid://84992140051932",
			TEXTURE,
			Vector3.new(2.1, 2.1, 1.8),
			Vector3.new(-3.45, 4.05, 4.5)
		),
		Glow = false,
		Pivot = Vector3.new(-3.45, 4.05, 4.5),
		Motion = "spinY",
		Amp = 90,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Orb",
		Mesh = mesh(
			"rbxassetid://124073537562737",
			"",
			Vector3.new(1.521, 2.121, 1.221),
			Vector3.new(-3.45, 4.05, 4.5)
		),
		Glow = true,
		Pivot = Vector3.new(-3.45, 4.05, 4.5),
		Motion = "spinY",
		Amp = 90,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://93014823785835",
			TEXTURE,
			Vector3.new(4.2, 1.8, 0.3),
			Vector3.new(0, 10.8, -1.05)
		),
		Glow = false,
		Pivot = Vector3.new(0, 9, -3.9),
		Motion = "rockZ",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
}
for _, part in Moving do
	table.freeze(part)
end
table.freeze(Moving)

local Level10: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Dragon",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://119851944201043",
		Tile = 4.8,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(255, 200, 48),
	Head = Vector3.new(0, 10.796, -1.05),
})

return Level10
