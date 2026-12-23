--!strict
-- MapPiece: one piece of the voxel map (spec 003), as Config/MapPieces lists them. Its origin is the
-- middle of its base, on the ground; x goes east and z towards the plots.

-- A box of a piece that a character walks round, from the origin of the piece.
export type Solid = { read Center: Vector3, read Size: Vector3 }

export type MapPiece = {
	-- Its mesh, "" when all of it glows.
	read MeshId: string,
	-- How big its mesh is and where the middle of it goes, from the origin of the piece.
	read Size: Vector3,
	read Offset: Vector3,
	-- The mesh of what glows on it, "" when nothing does.
	read GlowMeshId: string,
	read GlowSize: Vector3,
	read GlowOffset: Vector3,
	read TextureId: string,
	-- Whether the game gives it its colour; if not, it comes with its own.
	read Tinted: boolean,
	read Solids: { Solid },
	-- How far round its middle it keeps off holes, mud, rocks and beasts, when it stands in the field of
	-- a stage: there it is planted where nothing of that lies. 0 for a piece that is always there.
	read Room: number,
	-- Whether no beast sleeps close to it: a skull, or what stands over the path.
	read Quiet: boolean,
}

return {}
