--!strict
-- CartModels/FarmCart: the meshes of Farm Cart (spec 005). Written by `py -m cartgen luau`: do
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

local FarmCart: CartModel.CartModel = table.freeze({
	Body = {
		mesh(
			"rbxassetid://114624881243222",
			STUDS,
			Vector3.new(7.3, 3.85, 10.264),
			Vector3.new(0, 1.325, 0.018)
		),
	},
	Glow = {
		mesh(
			"rbxassetid://126118102108445",
			"",
			Vector3.new(7.3, 1, 1.5),
			Vector3.new(0, 2.25, 4.4)
		),
	},
	Wheels = {
		wheel(
			mesh(
				"rbxassetid://130492654301712",
				STUDS,
				Vector3.new(1, 4, 4),
				Vector3.new(-3.6, 1.4, 0.5)
			),
			Vector3.new(-3.6, 1.4, 0.5),
			2,
			false
		),
		wheel(
			mesh(
				"rbxassetid://130492654301712",
				STUDS,
				Vector3.new(1, 4, 4),
				Vector3.new(3.6, 1.4, 0.5)
			),
			Vector3.new(3.6, 1.4, 0.5),
			2,
			false
		),
	},
	Tongue = mesh(
		"rbxassetid://122183913159080",
		STUDS,
		Vector3.new(1.75, 0.75, 4.575),
		Vector3.new(0, 0, -2.012)
	),
	Grip = mesh("rbxassetid://73461777621578", STUDS, Vector3.new(3, 0.5, 1), Vector3.new(0, 0, 0)),
	Damage = {
		mesh(
			"rbxassetid://129751805927600",
			STUDS,
			Vector3.new(6.069, 2.623, 6.1),
			Vector3.new(0.769, 2.326, 1.5)
		),
		mesh(
			"rbxassetid://137331793041341",
			STUDS,
			Vector3.new(7.948, 2.623, 6.325),
			Vector3.new(-0.171, 2.326, 1.613)
		),
		mesh(
			"rbxassetid://110177174057658",
			STUDS,
			Vector3.new(8.199, 2.787, 8.131),
			Vector3.new(-0.045, 2.243, 0.95)
		),
	},
})

return FarmCart
