--!strict
-- TreadmillModel: the model of the treadmill of one level (spec 005), as Config/TreadmillModels lists
-- them. Its origin is the middle of its base, on the ground, and its head is at the end of the smaller z,
-- where the runner faces. It fits in the treadmill of WorldLayout.
local ModelMesh = require(script.Parent.ModelMesh)

type ModelMesh = ModelMesh.ModelMesh

-- How a part moves round its pivot: a turn that goes on (Amp in degrees per second), a swing (Amp in
-- degrees) or a shift up and down (Amp in studs).
export type Motion = "spinX" | "spinY" | "spinZ" | "rockX" | "rockY" | "rockZ" | "bob"

-- A part that moves. Its pivot is from the origin of the model; Speed is swings per second and Phase
-- goes from 0 to 1.
export type Moving = {
	read Name: string,
	read Mesh: ModelMesh,
	read Glow: boolean,
	read Pivot: Vector3,
	read Motion: Motion,
	read Amp: number,
	read Speed: number,
	read Phase: number,
}

-- The belt is a block whose texture runs: Tile is how many studs of belt one image covers.
export type Belt = {
	read TextureId: string,
	read Tile: number,
	read Size: Vector3,
	read Center: Vector3,
}

export type TreadmillModel = {
	read Name: string,
	read Body: { ModelMesh },
	read Glow: { ModelMesh },
	read Moving: { Moving },
	read Belt: Belt,
	-- The colour of its effects, and where they go: the middle of its head.
	read Accent: Color3,
	read Head: Vector3,
}

return {}
