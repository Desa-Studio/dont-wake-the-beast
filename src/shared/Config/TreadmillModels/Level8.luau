--!strict
-- TreadmillModels/Level8: Horned, the treadmill of level 8. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://80724307215738"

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
		"rbxassetid://124433598913823",
		TEXTURE,
		Vector3.new(9, 9.9, 13.8),
		Vector3.new(0, 4.95, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://98988102897299",
		"",
		Vector3.new(9.021, 8.4, 12.921),
		Vector3.new(0, 5.1, -0.45)
	),
}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://100707610654992",
			TEXTURE,
			Vector3.new(5.4, 7.8, 4.2),
			Vector3.new(0, 9.9, -1.8)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.8, -3.9),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://129565229979595",
			"",
			Vector3.new(3.621, 1.05, 0.31),
			Vector3.new(0, 8.775, -1.045)
		),
		Glow = true,
		Pivot = Vector3.new(0, 7.8, -3.9),
		Motion = "rockX",
		Amp = 4,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Crest",
		Mesh = mesh(
			"rbxassetid://72651652241549",
			TEXTURE,
			Vector3.new(8.4, 6.6, 1.2),
			Vector3.new(0, 9.6, -4.5)
		),
		Glow = false,
		Pivot = Vector3.new(0, 6.9, -4.5),
		Motion = "rockZ",
		Amp = 2.5,
		Speed = 0.5,
		Phase = 0.25,
	},
	{
		Name = "Crest",
		Mesh = mesh(
			"rbxassetid://109629473196745",
			"",
			Vector3.new(7.821, 6.621, 1.221),
			Vector3.new(0, 9.6, -4.5)
		),
		Glow = true,
		Pivot = Vector3.new(0, 6.9, -4.5),
		Motion = "rockZ",
		Amp = 2.5,
		Speed = 0.5,
		Phase = 0.25,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://115754747044015",
			TEXTURE,
			Vector3.new(4.8, 3.3, 1.2),
			Vector3.new(1.5, 3.75, -6.3)
		),
		Glow = false,
		Pivot = Vector3.new(0, 3, -6.45),
		Motion = "rockZ",
		Amp = 8,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Tail",
		Mesh = mesh(
			"rbxassetid://127718236153457",
			"",
			Vector3.new(1.521, 2.121, 0.921),
			Vector3.new(3.15, 4.35, -6.45)
		),
		Glow = true,
		Pivot = Vector3.new(0, 3, -6.45),
		Motion = "rockZ",
		Amp = 8,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://96993850797760",
			TEXTURE,
			Vector3.new(4.8, 1.8, 0.3),
			Vector3.new(0, 9, -0.75)
		),
		Glow = false,
		Pivot = Vector3.new(0, 7.8, -3.9),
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

local Level8: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Horned",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://106432912279798",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(255, 90, 24),
	Head = Vector3.new(0, 9, -0.75),
})

return Level8
