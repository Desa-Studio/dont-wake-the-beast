--!strict
-- World: the sizes of the map, in studs. The row of plots runs along X with its front edge on
-- z = 0; the plaza lies in front of it and the biomes go on from there, towards the smaller z.

export type WorldConfig = {
	-- One plot per player of a full server (Config/Game.MaxPlayers).
	read PlotCount: number,
	read PlotWidth: number,
	read PlotDepth: number,
	-- The space between two plots.
	read PlotGap: number,
	read PlazaDepth: number,
	read MeadowLength: number,
	-- The biomes in the order the strips follow each other from the plaza (decision D78). One that
	-- Config/Biomes lacks does not exist for anybody.
	read BiomeOrder: { string },
	-- How wide the strip of every biome is, at least: never narrower than the row of plots.
	read StripWidth: number,
	-- How high the invisible walls around the map are.
	read EdgeHeight: number,
	-- The longest step on the ground that Services/Hazards counts as walking from one frame to
	-- the next; a longer one is a teleport. A sprint covers about 22 studs a second.
	read MaxStepStuds: number,
	-- How many studs a step on the ground may go beyond what the player's speed covers in that
	-- frame before Services/Hazards counts it as a teleport (decision D80); replaces MaxStepStuds
	-- from R001-T063.
	read StepSlackStuds: number,
	-- The spots of a pen where its beasts are shown: a grid of PenColumns by PenRows, as many as
	-- the biggest pen holds (Config/Economy.PenMax).
	read PenColumns: number,
	read PenRows: number,
	-- How close the camera must be to the middle of a pen for a client to draw its beasts and its
	-- coins; the player's own pen is always drawn.
	read PenViewDistance: number,
	-- How much farther the camera must go before a client stops drawing a pen it draws, so a
	-- camera at the edge of the reach does not build and drop it over and over.
	read PenViewMargin: number,
}

-- Provisional: a first guess for the grey world, until the playtests of sprint 2.
local World: WorldConfig = table.freeze({
	PlotCount = 8,
	PlotWidth = 40,
	PlotDepth = 50,
	PlotGap = 6,
	PlazaDepth = 60,
	MeadowLength = 400,
	BiomeOrder = table.freeze({ "Meadow", "Swamp", "Canyon" }),
	StripWidth = 120,
	EdgeHeight = 50,
	MaxStepStuds = 25,
	StepSlackStuds = 2,
	PenColumns = 6,
	PenRows = 5,
	-- Three plot widths: the plots on each side and a little more (plan of sprint 3).
	PenViewDistance = 120,
	PenViewMargin = 10,
})

return World
