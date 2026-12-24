--!strict
-- CartModels/IronHauler: the meshes of Iron Hauler (spec 005). Written by `py -m cartgen luau`: do
-- not edit it, change cartgen/carts and write it again.
local CartModel = require(script.Parent.Parent.Parent.Types.CartModel)
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)

local STUDS = "rbxassetid://83717475543933"

local function mesh(
	id: string,
	texture: string,
	size: Vector3,
	offset: Vector3
): ModelMesh.ModelMesh
	return table.freeze({ MeshId = id, TextureId = texture, Size = size, Offset = offset })
end

local function wheel(
	of: ModelMesh.ModelMesh,
	pivot: Vector3,
	radius: number,
	glow: boolean
): CartModel.Wheel
	return table.freeze({ Mesh = of, Pivot = pivot, Radius = radius, Glow = glow })
end

local IronHauler: CartModel.CartModel = table.freeze({
	Body = {
		mesh(
			"rbxassetid://125308058438564",
			STUDS,
			Vector3.new(8.5, 4, 11),
			Vector3.new(0, 1.8, 0.5)
		),
	},
	Glow = {
		mesh(
			"rbxassetid://130314146105591",
			"",
			Vector3.new(6.5, 1.25, 10.25),
			Vector3.new(0, 1.675, -0.125)
		),
	},
	Wheels = {
		wheel(
			mesh(
				"rbxassetid://90351469560101",
				STUDS,
				Vector3.new(1, 2.5, 2.5),
				Vector3.new(-3.8, 0.55, -3)
			),
			Vector3.new(-3.8, 0.55, -3),
			1.25,
			false
		),
		wheel(
			mesh(
				"rbxassetid://90351469560101",
				STUDS,
				Vector3.new(1, 2.5, 2.5),
				Vector3.new(3.8, 0.55, -3)
			),
			Vector3.new(3.8, 0.55, -3),
			1.25,
			false
		),
		wheel(
			mesh(
				"rbxassetid://90351469560101",
				STUDS,
				Vector3.new(1, 2.5, 2.5),
				Vector3.new(-3.8, 0.55, 0)
			),
			Vector3.new(-3.8, 0.55, 0),
			1.25,
			false
		),
		wheel(
			mesh(
				"rbxassetid://90351469560101",
				STUDS,
				Vector3.new(1, 2.5, 2.5),
				Vector3.new(3.8, 0.55, 0)
			),
			Vector3.new(3.8, 0.55, 0),
			1.25,
			false
		),
		wheel(
			mesh(
				"rbxassetid://90351469560101",
				STUDS,
				Vector3.new(1, 2.5, 2.5),
				Vector3.new(-3.8, 0.55, 3)
			),
			Vector3.new(-3.8, 0.55, 3),
			1.25,
			false
		),
		wheel(
			mesh(
				"rbxassetid://90351469560101",
				STUDS,
				Vector3.new(1, 2.5, 2.5),
				Vector3.new(3.8, 0.55, 3)
			),
			Vector3.new(3.8, 0.55, 3),
			1.25,
			false
		),
	},
	Tongue = mesh(
		"rbxassetid://72686796834621",
		STUDS,
		Vector3.new(1.5, 0.75, 4.775),
		Vector3.new(0, 0, -1.912)
	),
	Grip = mesh(
		"rbxassetid://127352580742403",
		STUDS,
		Vector3.new(3, 0.5, 1),
		Vector3.new(0, 0, 0)
	),
	Damage = {
		mesh(
			"rbxassetid://77112365988006",
			STUDS,
			Vector3.new(6.519, 2.923, 6.65),
			Vector3.new(0.994, 2.576, 1.725)
		),
		mesh(
			"rbxassetid://83853135678234",
			STUDS,
			Vector3.new(8.848, 2.923, 6.875),
			Vector3.new(-0.171, 2.576, 1.838)
		),
		mesh(
			"rbxassetid://139737098585465",
			STUDS,
			Vector3.new(9.099, 3.087, 8.794),
			Vector3.new(-0.045, 2.493, 1.118)
		),
	},
})

return IronHauler
