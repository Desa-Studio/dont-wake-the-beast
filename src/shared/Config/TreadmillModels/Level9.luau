--!strict
-- TreadmillModels/Level9: Pack, the treadmill of level 9. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "rbxassetid://139595208522930"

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
		"rbxassetid://138319067968977",
		TEXTURE,
		Vector3.new(9, 12.3, 13.8),
		Vector3.new(0, 6.15, 0)
	),
}
table.freeze(Body)

local Glow: { ModelMesh.ModelMesh } = {
	mesh(
		"rbxassetid://93360559973233",
		"",
		Vector3.new(9.021, 11.411, 13.521),
		Vector3.new(0, 6.005, -0.15)
	),
}
table.freeze(Glow)

local Moving: { TreadmillModel.Moving } = {
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://101473518296817",
			TEXTURE,
			Vector3.new(4.2, 6.3, 6.3),
			Vector3.new(0, 11.85, -3.15)
		),
		Glow = false,
		Pivot = Vector3.new(0, 9, -4.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Head",
		Mesh = mesh(
			"rbxassetid://111899599559909",
			"",
			Vector3.new(3.021, 4.221, 1.21),
			Vector3.new(0, 10.8, -2.995)
		),
		Glow = true,
		Pivot = Vector3.new(0, 9, -4.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "SideL",
		Mesh = mesh(
			"rbxassetid://96638328848984",
			TEXTURE,
			Vector3.new(3.6, 4.8, 5.1),
			Vector3.new(-2.7, 8.1, -2.55)
		),
		Glow = false,
		Pivot = Vector3.new(-2.7, 6, -3.9),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.5,
		Phase = 0.2,
	},
	{
		Name = "SideL",
		Mesh = mesh(
			"rbxassetid://85141158967376",
			"",
			Vector3.new(2.421, 3.321, 1.361),
			Vector3.new(-2.7, 7.35, -2.17)
		),
		Glow = true,
		Pivot = Vector3.new(-2.7, 6, -3.9),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.5,
		Phase = 0.2,
	},
	{
		Name = "SideR",
		Mesh = mesh(
			"rbxassetid://136712898920424",
			TEXTURE,
			Vector3.new(3.6, 4.8, 5.1),
			Vector3.new(2.7, 8.1, -2.55)
		),
		Glow = false,
		Pivot = Vector3.new(2.7, 6, -3.9),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.5,
		Phase = 0.7,
	},
	{
		Name = "SideR",
		Mesh = mesh(
			"rbxassetid://120308718807783",
			"",
			Vector3.new(2.421, 3.321, 1.361),
			Vector3.new(2.7, 7.35, -2.17)
		),
		Glow = true,
		Pivot = Vector3.new(2.7, 6, -3.9),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.5,
		Phase = 0.7,
	},
	{
		Name = "TailL",
		Mesh = mesh(
			"rbxassetid://139128710441287",
			TEXTURE,
			Vector3.new(1.8, 5.1, 1.5),
			Vector3.new(-3.6, 6.15, -6.15)
		),
		Glow = false,
		Pivot = Vector3.new(-3.75, 3.6, -6.45),
		Motion = "rockZ",
		Amp = 9,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "TailL",
		Mesh = mesh(
			"rbxassetid://103323069570731",
			"",
			Vector3.new(1.821, 3.321, 1.521),
			Vector3.new(-3.6, 7.05, -6.15)
		),
		Glow = true,
		Pivot = Vector3.new(-3.75, 3.6, -6.45),
		Motion = "rockZ",
		Amp = 9,
		Speed = 1,
		Phase = 0,
	},
	{
		Name = "TailR",
		Mesh = mesh(
			"rbxassetid://91757197740853",
			TEXTURE,
			Vector3.new(1.8, 5.1, 1.5),
			Vector3.new(3.6, 6.15, -6.15)
		),
		Glow = false,
		Pivot = Vector3.new(3.75, 3.6, -6.45),
		Motion = "rockZ",
		Amp = 9,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "TailR",
		Mesh = mesh(
			"rbxassetid://72360562045616",
			"",
			Vector3.new(1.821, 3.321, 1.521),
			Vector3.new(3.6, 7.05, -6.15)
		),
		Glow = true,
		Pivot = Vector3.new(3.75, 3.6, -6.45),
		Motion = "rockZ",
		Amp = 9,
		Speed = 1,
		Phase = 0.5,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://105081755826124",
			TEXTURE,
			Vector3.new(4.2, 1.8, 0.3),
			Vector3.new(0, 11.4, -2.25)
		),
		Glow = false,
		Pivot = Vector3.new(0, 9, -4.5),
		Motion = "rockZ",
		Amp = 5,
		Speed = 0.5,
		Phase = 0,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://92583220854019",
			TEXTURE,
			Vector3.new(3, 1.2, 0.3),
			Vector3.new(-2.7, 7.8, -1.65)
		),
		Glow = false,
		Pivot = Vector3.new(-2.7, 6, -3.9),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.5,
		Phase = 0.2,
	},
	{
		Name = "Lids",
		Mesh = mesh(
			"rbxassetid://134710277961342",
			TEXTURE,
			Vector3.new(3, 1.2, 0.3),
			Vector3.new(2.7, 7.8, -1.65)
		),
		Glow = false,
		Pivot = Vector3.new(2.7, 6, -3.9),
		Motion = "rockX",
		Amp = 5,
		Speed = 0.5,
		Phase = 0.7,
	},
}
for _, part in Moving do
	table.freeze(part)
end
table.freeze(Moving)

local Level9: TreadmillModel.TreadmillModel = table.freeze({
	Name = "Pack",
	Body = Body,
	Glow = Glow,
	Moving = Moving,
	Belt = table.freeze({
		TextureId = "rbxassetid://99556571713197",
		Tile = 3.6,
		Size = Vector3.new(4.8, 0.3, 9.9),
		Center = Vector3.new(0, 0.75, 1.35),
	}),
	Accent = Color3.fromRGB(176, 96, 255),
	Head = Vector3.new(0, 9.365, -1.911),
})

return Level9
