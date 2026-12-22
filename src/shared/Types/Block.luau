--!strict
-- Block: one piece of what a client draws from data: a beast, or the decoration of a biome.

-- `Offset` is where its middle is from the origin of the whole, and `Tilt` how it is turned
-- there, in degrees as Part.Orientation takes them. Without a `Material` it takes the one of the
-- whole, and without a `Shape` it is a plain block. A Wedge falls from its back (+Z) to the front.
export type Block = {
	read Name: string,
	read Size: Vector3,
	read Offset: Vector3,
	read Color: Color3,
	read Material: Enum.Material?,
	read Shape: Enum.PartType?,
	read Tilt: Vector3?,
}

return {}
