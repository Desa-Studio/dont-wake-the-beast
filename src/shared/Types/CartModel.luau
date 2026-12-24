--!strict
-- CartModel: the model of one cart (spec 005), as Config/CartModels lists them in the order of
-- Config/Carts. Its origin is the middle of the server's body of the cart, whose front is the smaller z.
local ModelMesh = require(script.Parent.ModelMesh)

type ModelMesh = ModelMesh.ModelMesh

-- A wheel turns about x round its pivot, as the cart goes.
export type Wheel = { read Mesh: ModelMesh, read Pivot: Vector3, read Radius: number }

export type CartModel = {
	read Body: { ModelMesh },
	read Glow: { ModelMesh },
	read Wheels: { Wheel },
	-- What is drawn over it as its cage breaks, from the first crack to the last.
	read Damage: { ModelMesh },
}

return {}
