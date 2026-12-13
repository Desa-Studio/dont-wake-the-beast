--!strict
-- Biomes: what each biome holds and where, as shares of its strip's length, counted from the
-- plaza. Starting values (decision D54): the trip check of sprint 2 tunes them.

-- Where `count` beasts of `species` sleep: between `from` and `to` of the strip's length.
export type SpawnBand = {
	read species: string,
	read count: number,
	read from: number,
	read to: number,
}

-- Rows of potholes across the strip between `From` and `To` of its length, from the plaza, from
-- wall to wall. The rows go in pairs, the second shifted half a period: as `Gap` is smaller than
-- `Width`, each pair covers the whole width, and a straight walk to the plaza crosses at least
-- one pothole per pair (decision D60).
export type PotholeConfig = {
	read Rows: number,
	read From: number,
	read To: number,
	-- Across the strip (x) and along it (z), in studs.
	read Width: number,
	read Depth: number,
	-- The space between two potholes of a row.
	read Gap: number,
}

export type BiomeConfig = {
	-- From the most common species to the rarest, each farther from the plaza.
	read Species: { SpawnBand },
	read Potholes: PotholeConfig,
	-- How close to the sides of the strip a beast may sleep, in studs.
	read EdgeMargin: number,
	-- How far, at least, a beast respawns from where the last one slept, in studs.
	read RespawnShift: number,
}

local Biomes: { [string]: BiomeConfig } = {
	Meadow = table.freeze({
		Species = table.freeze({
			table.freeze({ species = "meadow_common", count = 5, from = 0.2, to = 0.4 }),
			table.freeze({ species = "meadow_uncommon", count = 3, from = 0.4, to = 0.6 }),
			table.freeze({ species = "meadow_rare", count = 2, from = 0.6, to = 0.8 }),
			table.freeze({ species = "meadow_epic", count = 1, from = 0.8, to = 0.97 }),
		}),
		Potholes = table.freeze({
			Rows = 8,
			From = 0.02,
			To = 0.18,
			Width = 10,
			Depth = 4,
			Gap = 6,
		}),
		EdgeMargin = 8,
		RespawnShift = 20,
	}),
}
table.freeze(Biomes)

return Biomes
