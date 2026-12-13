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
	-- How wide the strip of every biome is, at least: never narrower than the row of plots.
	read StripWidth: number,
	-- How high the invisible walls around the map are.
	read EdgeHeight: number,
}

-- Provisional: a first guess for the grey world, until the playtests of sprint 2.
local World: WorldConfig = table.freeze({
	PlotCount = 8,
	PlotWidth = 40,
	PlotDepth = 50,
	PlotGap = 6,
	PlazaDepth = 60,
	MeadowLength = 400,
	StripWidth = 120,
	EdgeHeight = 50,
})

return World
