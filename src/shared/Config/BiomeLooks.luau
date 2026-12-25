--!strict
-- BiomeLooks: what each client draws over the hazards that the server lays in a biome: the pieces of
-- the map (Config/MapPieces) that cover its rocks and its mud, and the earth of its potholes. The rest
-- of a biome are pieces with a place of their own (Config/Landmarks, spec 003).

-- The earth of a pothole: the wall that shows round its dark bottom, the ground dug up around it and the clods
-- on its edge. Only the wall is of the server (World/Strips).
export type HoleLook = { read Wall: Color3, read Rim: Color3, read Clod: Color3 }

export type BiomeLook = {
	read Hole: HoleLook,
	-- The piece that covers a pool of mud; nil for a biome without mud.
	read Mud: string?,
	-- The pieces that may cover a rock, each for the rocks nearest to its size. None without rocks.
	read Rocks: { string },
}

local RGB = Color3.fromRGB

local NONE: { string } = {}
table.freeze(NONE)
local CANYON_ROCKS: { string } = table.freeze({
	"CanyonRock6",
	"CanyonRock8",
	"CanyonRock9",
	"CanyonRock10",
	"CanyonRock12",
})
local FROST_ROCKS: { string } = table.freeze({
	"FrostRock6",
	"FrostRock8",
	"FrostRock9",
	"FrostRock10",
	"FrostRock12",
})
local VOLCANO_ROCKS: { string } = table.freeze({
	"VolcanoRock6",
	"VolcanoRock8",
	"VolcanoRock9",
	"VolcanoRock10",
	"VolcanoRock12",
})

local function holeOf(wall: Color3, rim: Color3, clod: Color3): HoleLook
	return table.freeze({ Wall = wall, Rim = rim, Clod = clod })
end

local MEADOW: BiomeLook = table.freeze({
	Hole = holeOf(RGB(66, 42, 30), RGB(112, 74, 48), RGB(164, 112, 70)),
	Rocks = NONE,
})
local SWAMP: BiomeLook = table.freeze({
	Hole = holeOf(RGB(52, 38, 26), RGB(84, 66, 42), RGB(134, 108, 68)),
	Mud = "MudPool",
	Rocks = NONE,
})
local CANYON: BiomeLook = table.freeze({
	Hole = holeOf(RGB(74, 36, 26), RGB(122, 62, 40), RGB(196, 112, 70)),
	Mud = "MudPool",
	Rocks = CANYON_ROCKS,
})
local FROST: BiomeLook = table.freeze({
	Hole = holeOf(RGB(44, 66, 96), RGB(84, 118, 152), RGB(168, 204, 230)),
	Rocks = FROST_ROCKS,
})
-- Its ground is dark: here the earth is lighter than it.
local VOLCANO: BiomeLook = table.freeze({
	Hole = holeOf(RGB(84, 46, 42), RGB(178, 122, 104), RGB(214, 158, 134)),
	Mud = "AshPool",
	Rocks = VOLCANO_ROCKS,
})

local BiomeLooks: { [string]: BiomeLook } = {
	Meadow = MEADOW,
	Swamp = SWAMP,
	Canyon = CANYON,
	Frost = FROST,
	Volcano = VOLCANO,
}
table.freeze(BiomeLooks)

return BiomeLooks
