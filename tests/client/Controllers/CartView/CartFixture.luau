--!strict
-- CartFixture: two carts the specs of CartView draw instead of those of Config/CartModels, whose meshes
-- come and go with what is uploaded: a plain one, number 1, and one whose wheels glow, number 4.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartModel = require(ReplicatedStorage.Shared.Types.CartModel)
local ModelMesh = require(ReplicatedStorage.Shared.Types.ModelMesh)

local RADIUS = 1.5

-- The mesh `id` of the fixture, a box of `size` with its middle at `offset`.
local function mesh(id: string, size: Vector3, offset: Vector3): ModelMesh.ModelMesh
	return { MeshId = `rbxassetid://{id}`, TextureId = "", Size = size, Offset = offset }
end

-- Two wheels at each side, each with a ring that glows if `glows`. Their middle is a little off their
-- axle, as that of a wheel with something nailed on it.
local function wheels(cart: number, glows: boolean): { CartModel.Wheel }
	local made: { CartModel.Wheel } = {}
	for _, z in { -2, 2 } do
		for _, side in { -1, 1 } do
			local pivot = Vector3.new(side * 3.4, 0.9, z)
			local rim = mesh(`{cart}1`, Vector3.new(1, 3, 3), pivot + Vector3.new(0, 0.1, 0))
			table.insert(made, { Mesh = rim, Pivot = pivot, Radius = RADIUS, Glow = false })
			if glows then
				local ring = mesh(`{cart}2`, Vector3.new(0.5, 2, 2), pivot + Vector3.new(0, 0.1, 0))
				table.insert(made, { Mesh = ring, Pivot = pivot, Radius = RADIUS, Glow = true })
			end
		end
	end
	return made
end

local function cart(number: number, glows: boolean): CartModel.CartModel
	local damage: { ModelMesh.ModelMesh } = {}
	for step = 1, 3 do
		local size = Vector3.new(5, step, 5)
		table.insert(damage, mesh(`{number}3{step}`, size, Vector3.new(0, 2, 1)))
	end
	return {
		Body = { mesh(`{number}4`, Vector3.new(6, 3, 7), Vector3.new(0, 2.2, 0.1)) },
		Glow = { mesh(`{number}5`, Vector3.new(1, 0.75, 1), Vector3.new(2.7, 2.8, 3.5)) },
		Wheels = wheels(number, glows),
		Grip = mesh(`{number}6`, Vector3.new(3, 0.5, 1), Vector3.zero),
		Tongue = mesh(`{number}7`, Vector3.new(1, 0.7, 4.6), Vector3.new(0, 0, -2)),
		Damage = damage,
	}
end

local CartFixture: { [number]: CartModel.CartModel } = {
	[1] = cart(1, false),
	[4] = cart(4, true),
}

return CartFixture
