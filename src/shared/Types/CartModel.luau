--!strict
-- CartModel: the model of one cart (spec 005), as Config/CartModels lists them in the order of
-- Config/Carts. Its origin is the middle of the server's body of the cart, whose front is the smaller z.
local ModelMesh = require(script.Parent.ModelMesh)

type ModelMesh = ModelMesh.ModelMesh

-- What turns about x round its pivot as the cart goes: a wheel, or what glows on one.
export type Wheel = {
	read Mesh: ModelMesh,
	read Pivot: Vector3,
	read Radius: number,
	read Glow: boolean,
}

export type CartModel = {
	read Body: { ModelMesh },
	read Glow: { ModelMesh },
	read Wheels: { Wheel },
	-- The bar the player pulls from, fixed to their root, and what joins it to the hitch of the cart
	-- (decision D11). The offset of the bar is from the middle of the two hands; that of the tongue,
	-- from the hitch, with the hands towards the smaller z.
	read Grip: ModelMesh,
	read Tongue: ModelMesh,
	-- What is drawn over it as its cage breaks, from the first crack to the last.
	read Damage: { ModelMesh },
}

return {}
