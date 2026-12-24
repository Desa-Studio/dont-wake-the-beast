--!strict
-- ModelMesh: one mesh of a model the client draws, such as a treadmill or a cart (spec 005). Lengths
-- are studs, and `Offset` is where the middle of its box is from the origin of the model.

export type ModelMesh = {
	read MeshId: string,
	-- "" when its colours are in its vertices.
	read TextureId: string,
	read Size: Vector3,
	read Offset: Vector3,
}

return {}
