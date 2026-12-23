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
	-- The biomes in the order the strips follow each other from the plaza (decision D78). One that
	-- Config/Biomes lacks does not exist for anybody.
	read BiomeOrder: { string },
	-- How wide the strip of every biome is, centred on the row of plots and narrower than it
	-- (decision D03 of spec 003).
	read StageWidth: number,
	-- How high the invisible walls around the map are.
	read EdgeHeight: number,
	-- How many studs a step on the ground may go beyond what the fastest player covers in that
	-- frame (Config/Movement.BaseWalkSpeed × MaxFactor × dt) before Services/Hazards counts it as a
	-- teleport or a push, not a walk (decision D80).
	read StepSlackStuds: number,
	-- The collision group of the beasts asleep in the world: a character walks round them and a
	-- cart goes through them.
	read BeastGroup: string,
	-- The collision group of what stands solid on the ground, such as a treadmill or a piece of the map: a
	-- character walks round it and a cart goes through it.
	read FurnitureGroup: string,
	-- The variant of plastic with studs that the ground wears (MaterialService in default.project.json).
	read StudVariant: string,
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
	BiomeOrder = table.freeze({ "Meadow", "Swamp", "Canyon", "Frost", "Volcano" }),
	StageWidth = 200,
	EdgeHeight = 50,
	StepSlackStuds = 2,
	BeastGroup = "Beasts",
	FurnitureGroup = "Furniture",
	StudVariant = "Studs",
	PenColumns = 6,
	PenRows = 5,
	-- Three plot widths: the plots on each side and a little more (plan of sprint 3).
	PenViewDistance = 120,
	PenViewMargin = 10,
})

return World
