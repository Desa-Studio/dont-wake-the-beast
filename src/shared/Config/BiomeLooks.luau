--!strict
-- BiomeLooks: what each client draws over the hazards that the server lays in a biome: the pieces of
-- the map (Config/MapPieces) that cover its rocks and its mud, and the rims of its potholes. The rest
-- of a biome are pieces with a place of their own (Config/Landmarks, spec 003).

export type BiomeLook = {
	-- The earth round its potholes.
	read Rim: Color3,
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

local MEADOW: BiomeLook = table.freeze({ Rim = RGB(216, 191, 136), Rocks = NONE })
local SWAMP: BiomeLook = table.freeze({ Rim = RGB(140, 122, 84), Mud = "MudPool", Rocks = NONE })
local CANYON: BiomeLook =
	table.freeze({ Rim = RGB(168, 92, 58), Mud = "MudPool", Rocks = CANYON_ROCKS })
local FROST: BiomeLook = table.freeze({ Rim = RGB(123, 166, 196), Rocks = FROST_ROCKS })
local VOLCANO: BiomeLook =
	table.freeze({ Rim = RGB(217, 160, 138), Mud = "AshPool", Rocks = VOLCANO_ROCKS })

local BiomeLooks: { [string]: BiomeLook } = {
	Meadow = MEADOW,
	Swamp = SWAMP,
	Canyon = CANYON,
	Frost = FROST,
	Volcano = VOLCANO,
}
table.freeze(BiomeLooks)

return BiomeLooks
