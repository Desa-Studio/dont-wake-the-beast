--!strict
-- Landmark: a piece of the map (Config/MapPieces) in a fixed place, as Config/Landmarks lists them.

export type Landmark = {
	-- Its name in Config/MapPieces.
	read Piece: string,
	-- Where its origin goes in the world, in studs.
	read At: Vector3,
	-- Quarter turns, from 0 to 3, seen from above against the clock.
	read Turn: number,
	-- Only the trees on the slopes are not 1: scaled, the studs do not match those of the ground (D20).
	read Scale: number,
	-- The colour of a piece that the game colours.
	read Tint: Color3?,
}

return {}
