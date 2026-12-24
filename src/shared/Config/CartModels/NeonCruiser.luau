--!strict
-- CartModels/NeonCruiser: the meshes of Neon Cruiser (spec 005). Written by `py -m cartgen luau`: do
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

local NeonCruiser: CartModel.CartModel = table.freeze({
	Body = {
		mesh(
			"rbxassetid://103495721497555",
			STUDS,
			Vector3.new(7, 3.25, 11.75),
			Vector3.new(0, 1.675, -0.125)
		),
	},
	Glow = {
		mesh(
			"rbxassetid://127231030489996",
			"",
			Vector3.new(7, 4.25, 12.25),
			Vector3.new(0, 1.925, -0.625)
		),
	},
	Wheels = {
		wheel(
			mesh(
				"rbxassetid://132927596437029",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-4.05, 0.8, -3)
			),
			Vector3.new(-4.05, 0.8, -3),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://101919711394098",
				"",
				Vector3.new(0.5, 2.5, 2.5),
				Vector3.new(-4.05, 0.8, -3)
			),
			Vector3.new(-4.05, 0.8, -3),
			1.5,
			true
		),
		wheel(
			mesh(
				"rbxassetid://132927596437029",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(4.05, 0.8, -3)
			),
			Vector3.new(4.05, 0.8, -3),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://101919711394098",
				"",
				Vector3.new(0.5, 2.5, 2.5),
				Vector3.new(4.05, 0.8, -3)
			),
			Vector3.new(4.05, 0.8, -3),
			1.5,
			true
		),
		wheel(
			mesh(
				"rbxassetid://132927596437029",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-4.05, 0.8, 3)
			),
			Vector3.new(-4.05, 0.8, 3),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://101919711394098",
				"",
				Vector3.new(0.5, 2.5, 2.5),
				Vector3.new(-4.05, 0.8, 3)
			),
			Vector3.new(-4.05, 0.8, 3),
			1.5,
			true
		),
		wheel(
			mesh(
				"rbxassetid://132927596437029",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(4.05, 0.8, 3)
			),
			Vector3.new(4.05, 0.8, 3),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://101919711394098",
				"",
				Vector3.new(0.5, 2.5, 2.5),
				Vector3.new(4.05, 0.8, 3)
			),
			Vector3.new(4.05, 0.8, 3),
			1.5,
			true
		),
	},
	Tongue = mesh(
		"rbxassetid://102415350960161",
		STUDS,
		Vector3.new(1.25, 0.575, 4.725),
		Vector3.new(0, 0.038, -1.938)
	),
	Grip = mesh("rbxassetid://74848052201661", STUDS, Vector3.new(3, 0.5, 1), Vector3.new(0, 0, 0)),
	Damage = {
		mesh(
			"rbxassetid://135497558559587",
			STUDS,
			Vector3.new(6.486, 3.073, 7.35),
			Vector3.new(0.91, 2.651, 2.125)
		),
		mesh(
			"rbxassetid://99869911864520",
			STUDS,
			Vector3.new(8.648, 3.073, 7.575),
			Vector3.new(-0.171, 2.651, 2.238)
		),
		mesh(
			"rbxassetid://122086672504009",
			STUDS,
			Vector3.new(8.899, 3.237, 9.381),
			Vector3.new(-0.045, 2.568, 1.575)
		),
	},
})

return NeonCruiser
