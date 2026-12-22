--!strict
-- Decor: how the look of a biome is written: what is scattered over it and round it, only to be seen
-- (R001-T069). Lengths are studs and turns are degrees.
local BlockTypes = require(script.Parent.Block)

-- One thing that is scattered: its blocks from the ground under its middle, and how far round it
-- nothing else of the map may be.
export type Prefab = { read Room: number, read Blocks: { BlockTypes.Block } }

-- Spots with `Clump` things each, taken in turns from `Prefabs`, at most `Spread` from the middle of
-- the spot, from Scale[1] to Scale[2] times as big and turned up to `Turn` either way.
export type Scatter = {
	read Prefabs: { Prefab },
	read Count: number,
	read Clump: number,
	read Spread: number,
	read Scale: { number },
	read Turn: number,
}

-- A scatter beyond a side of the strip: between `From` and `To` studs past the wall, `Count` spots
-- on each side.
export type Border = { read Scatter: Scatter, read From: number, read To: number }

-- What marks the walls all round the strip, taken in turns from `Prefabs`: long pieces along Z, each a
-- little longer than `Length`, the ground it is given, and no wider than the 2 studs of a wall.
export type Edge = { read Prefabs: { Prefab }, read Length: number }

-- Blobs of another tone on the ground: `Count` of them, each a few discs up to `Size` across, with
-- one of `Floats` on every disc if it has it, as on still water.
export type Patch = {
	read Color: Color3,
	read Material: Enum.Material,
	read Count: number,
	read Size: number,
	read Floats: Prefab?,
}

export type BiomeLook = {
	-- What its ground is made of; the colour is the one of Config/Biomes.
	read Ground: Enum.Material,
	read Patches: { Patch },
	-- The torn ground round its potholes.
	read RoughColor: Color3,
	read RoughMaterial: Enum.Material,
	-- What stands inside the strip: nothing there may hide a beast (Rules/DecorRules.hides).
	read Field: { Scatter },
	-- What closes it, where the invisible walls are.
	read Edge: Edge,
	-- What stands past its sides, and past the end of the map when it is the first or the last.
	read Border: { Border },
	read BorderEnd: { Border },
	-- The rocks: the tones of their faces and what they are made of.
	read RockColors: { Color3 },
	read RockMaterial: Enum.Material,
}

-- Where one thing goes: which of the prefabs of its scatter it is, turned and as big as it is.
export type Spot = {
	read prefab: Prefab,
	read x: number,
	read z: number,
	read yaw: number,
	read scale: number,
}

return {}
