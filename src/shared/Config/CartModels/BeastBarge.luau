--!strict
-- CartModels/BeastBarge: the meshes of Beast Barge (spec 005). Written by `py -m cartgen luau`: do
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

local BeastBarge: CartModel.CartModel = table.freeze({
	Body = {
		mesh(
			"rbxassetid://84775640307324",
			STUDS,
			Vector3.new(8.05, 3.95, 14.85),
			Vector3.new(0, 1.925, -0.825)
		),
	},
	Glow = {
		mesh(
			"rbxassetid://79820518697754",
			"",
			Vector3.new(7.7, 2.2, 1.5),
			Vector3.new(0, 2.3, 5.85)
		),
	},
	Wheels = {
		wheel(
			mesh(
				"rbxassetid://96301862681555",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-4.2, 0.7, -3.1)
			),
			Vector3.new(-4.2, 0.7, -3.1),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://96301862681555",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(4.2, 0.7, -3.1)
			),
			Vector3.new(4.2, 0.7, -3.1),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://96301862681555",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-4.2, 0.7, 0.1)
			),
			Vector3.new(-4.2, 0.7, 0.1),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://96301862681555",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(4.2, 0.7, 0.1)
			),
			Vector3.new(4.2, 0.7, 0.1),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://96301862681555",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(-4.2, 0.7, 3.3)
			),
			Vector3.new(-4.2, 0.7, 3.3),
			1.5,
			false
		),
		wheel(
			mesh(
				"rbxassetid://96301862681555",
				STUDS,
				Vector3.new(1, 3, 3),
				Vector3.new(4.2, 0.7, 3.3)
			),
			Vector3.new(4.2, 0.7, 3.3),
			1.5,
			false
		),
	},
	Tongue = mesh(
		"rbxassetid://137693328712739",
		STUDS,
		Vector3.new(1.5, 0.75, 4.725),
		Vector3.new(0, 0, -1.938)
	),
	Grip = mesh(
		"rbxassetid://113920131530547",
		STUDS,
		Vector3.new(3, 0.5, 1),
		Vector3.new(0, 0, 0)
	),
	Damage = {
		mesh(
			"rbxassetid://78643449541234",
			STUDS,
			Vector3.new(7.044, 3.173, 8),
			Vector3.new(1.032, 2.701, 2.3)
		),
		mesh(
			"rbxassetid://136119529549304",
			STUDS,
			Vector3.new(9.448, 3.173, 8.225),
			Vector3.new(-0.171, 2.701, 2.413)
		),
		mesh(
			"rbxassetid://132858252027837",
			STUDS,
			Vector3.new(9.699, 3.337, 10.369),
			Vector3.new(-0.045, 2.618, 1.581)
		),
	},
})

return BeastBarge
