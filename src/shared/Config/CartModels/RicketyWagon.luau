--!strict
-- CartModels/RicketyWagon: the meshes of Rickety Wagon (spec 005). Written by `py -m cartgen luau`: do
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

local RicketyWagon: CartModel.CartModel = table.freeze({
	Body = {
		mesh(
			"rbxassetid://117429120765806",
			STUDS,
			Vector3.new(6.825, 3.136, 8),
			Vector3.new(0.087, 2.218, 0.25)
		),
	},
	Glow = {
		mesh(
			"rbxassetid://139516018733935",
			"",
			Vector3.new(1.5, 1, 1.5),
			Vector3.new(2.75, 2.7, 3.5)
		),
	},
	Wheels = {
		wheel(
			mesh(
				"rbxassetid://83806515499825",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-3.4, 0.9, -2)
			),
			Vector3.new(-3.4, 0.9, -2),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://83806515499825",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(3.4, 0.9, -2)
			),
			Vector3.new(3.4, 0.9, -2),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://83806515499825",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-3.4, 0.9, 2)
			),
			Vector3.new(-3.4, 0.9, 2),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://101073156504730",
				STUDS,
				Vector3.new(1.15, 3, 3),
				Vector3.new(3.4, 0.9, 2)
			),
			Vector3.new(3.4, 0.9, 2),
			1.5,
			false
		),
	},
	Tongue = mesh(
		"rbxassetid://97070991858567",
		STUDS,
		Vector3.new(1.25, 0.847, 4.5),
		Vector3.new(0, 0, -2.05)
	),
	Grip = mesh(
		"rbxassetid://108502647917864",
		STUDS,
		Vector3.new(3, 0.5, 1),
		Vector3.new(0, 0, 0)
	),
	Damage = {
		mesh(
			"rbxassetid://93434832525616",
			STUDS,
			Vector3.new(6.119, 2.423, 5.32),
			Vector3.new(0.794, 2.476, 1.21)
		),
		mesh(
			"rbxassetid://80650486237806",
			STUDS,
			Vector3.new(8.048, 2.423, 5.545),
			Vector3.new(-0.171, 2.476, 1.322)
		),
		mesh(
			"rbxassetid://84371785940319",
			STUDS,
			Vector3.new(8.299, 2.587, 7.126),
			Vector3.new(-0.045, 2.393, 0.772)
		),
	},
})

return RicketyWagon
