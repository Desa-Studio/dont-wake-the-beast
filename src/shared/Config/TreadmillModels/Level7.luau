--!strict
-- TreadmillModels/Level7: Stag, the treadmill of level 7. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://94842731990433"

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
		"rbxassetid://86077150667050",
		TEXTURE,
		Vector3.new(9, 10.2, 13.8),
		Vector3.new(0, 5.1, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://100963693592008",
		"",
		Vector3.new(1.521, 1.81, 2.1),
		Vector3.new(3.45, 1.505, 3.6)
	),
}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://100581771388053",
			TEXTURE,
			Vector3.new(9, 8.1, 5.4),
			Vector3.new(0, 10.95, -2.1)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.8, -3.6),
		Motion = "rockZ",
		Amp = 3,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://120185772386074",
			"",
			Vector3.new(9.021, 5.71, 3.321),
			Vector3.new(0, 12.155, -2.85)
		),
		Glow = true,
		Pivot = Vector3.new(0, 7.8, -3.6),
		Motion = "rockZ",
		Amp = 3,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://124393125685159",
			TEXTURE,
			Vector3.new(1.8, 2.7, 1.5),
			Vector3.new(0, 6.45, -6.15)
		),
		Glow = false,
		Pivot = Vector3.new(0, 5.4, -6.3),
		Motion = "rockZ",
		Amp = 14,
		Speed = 1.5,
		Phase = 0,
	},
	{
		Name = "WispL",
		Mesh = mesh(
			"rbxassetid://109935540561306",
			TEXTURE,
			Vector3.new(0.9, 1.2, 0.6),
			Vector3.new(-3.45, 5.7, 3)
		),
		Glow = false,
		Pivot = Vector3.new(-3.45, 4.2, 3.9),
		Motion = "bob",
		Amp = 0.6,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "WispL",
		Mesh = mesh(
			"rbxassetid://96732470326718",
			"",
			Vector3.new(0.921, 1.221, 0.621),
			Vector3.new(-3.45, 5.7, 3)
		),
		Glow = true,
		Pivot = Vector3.new(-3.45, 4.2, 3.9),
		Motion = "bob",
		Amp = 0.6,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "WispR",
		Mesh = mesh(
			"rbxassetid://110655425543615",
			TEXTURE,
			Vector3.new(0.9, 1.2, 0.6),
			Vector3.new(3.45, 4.2, 3.9)
		),
		Glow = false,
		Pivot = Vector3.new(3.45, 4.2, 3.9),
		Motion = "bob",
		Amp = 0.6,
		Speed = 0.5,
		Phase = 0.5,
	},
	{
		Name = "WispR",
		Mesh = mesh(
			"rbxassetid://79155255884054",
			"",
			Vector3.new(0.921, 1.221, 0.621),
			Vector3.new(3.45, 4.2, 3.9)
		),
		Glow = true,
		Pivot = Vector3.new(3.45, 4.2, 3.9),
		Motion = "bob",
		Amp = 0.6,
		Speed = 0.5,
		Phase = 0.5,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://81377650763637",
			TEXTURE,
			Vector3.new(4.2, 1.8, 0.3),
			Vector3.new(0, 9.3, -1.35)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.8, -3.6),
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

local Level7: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Stag",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://126245986704663",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(64, 232, 255),
	Head = Vector3.new(0, 9.3, -1.35),
})

return Level7
