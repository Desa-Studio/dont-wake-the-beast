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

-- Puddles of mud that slow whoever walks in them by Config/Trip.MudSlow (decision D80): `Count`
-- of them between `From` and `To` of the strip's length, each `Width` across and `Depth` along.
export type MudConfig = {
	read Count: number,
	read From: number,
	read To: number,
	read Width: number,
	read Depth: number,
}

-- Solid rocks a player bumps into (decision D80): `Count` of them between `From` and `To` of the
-- strip's length, each from MinSize to MaxSize studs wide and `Height` studs high.
export type RockConfig = {
	read Count: number,
	read From: number,
	read To: number,
	read MinSize: number,
	read MaxSize: number,
	read Height: number,
}

-- Wild beasts of `Species` that pace back and forth across the strip and ram whoever carries a
-- load (decision D80): `Count` of them between `From` and `To`, each over `Length` studs, there
-- and back in `Seconds`.
export type WildConfig = {
	read Count: number,
	read From: number,
	read To: number,
	read Species: string,
	read Length: number,
	read Seconds: number,
}

export type BiomeConfig = {
	-- How long its strip is, in studs, and the colour of its ground (decision D78).
	read Length: number,
	read Color: Color3,
	-- From the most common species to the rarest, each farther from the plaza.
	read Species: { SpawnBand },
	read Potholes: PotholeConfig,
	-- How close to the sides of the strip a beast may sleep or pace, in studs: the big pieces of the
	-- map stand nearer (decision D10 of spec 003).
	read EdgeMargin: number,
	-- How far, at least, a beast respawns from where the last one slept, in studs.
	read RespawnShift: number,
	-- The hazards a biome adds to its potholes; nil when it has none of that kind.
	read Mud: MudConfig?,
	read Rocks: RockConfig?,
	read Wild: WildConfig?,
}

local Biomes: { [string]: BiomeConfig } = {
	Meadow = table.freeze({
		Length = 400,
		Color = Color3.fromRGB(166, 226, 100),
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
		EdgeMargin = 24,
		RespawnShift = 20,
	}),
	-- Starting values (decision D78): the bands of Meadow, and four rows of potholes in the middle
	-- of the strip, as each biome keeps the hazards of the ones before it (spec), and 7 pools of
	-- mud: a straight walk across the strip meets a little more than one of them (decision D80).
	Swamp = table.freeze({
		Length = 400,
		Color = Color3.fromRGB(128, 140, 84),
		Species = table.freeze({
			table.freeze({ species = "swamp_common", count = 5, from = 0.2, to = 0.4 }),
			table.freeze({ species = "swamp_uncommon", count = 3, from = 0.4, to = 0.6 }),
			table.freeze({ species = "swamp_rare", count = 2, from = 0.6, to = 0.8 }),
			table.freeze({ species = "swamp_epic", count = 1, from = 0.8, to = 0.97 }),
		}),
		Potholes = table.freeze({
			Rows = 4,
			From = 0.45,
			To = 0.55,
			Width = 10,
			Depth = 4,
			Gap = 6,
		}),
		EdgeMargin = 24,
		RespawnShift = 20,
		Mud = table.freeze({
			Count = 7,
			From = 0.05,
			To = 0.95,
			Width = 30,
			Depth = 14,
		}),
	}),
	-- Starting values (decisions D78 and D80): the bands of Swamp, about half its mud, rocks that leave
	-- the way open (each at most 12 of the 200 studs across) and wild beasts at 16 studs per second,
	-- the pace of a new player. How many there are of each comes from decision D10 of spec 003. Its
	-- potholes lie right past its gate, before the first beast, so that no way home goes without them
	-- (decision D50 of spec 003).
	Canyon = table.freeze({
		Length = 400,
		Color = Color3.fromRGB(214, 150, 98),
		Species = table.freeze({
			table.freeze({ species = "canyon_common", count = 5, from = 0.2, to = 0.4 }),
			table.freeze({ species = "canyon_uncommon", count = 3, from = 0.4, to = 0.6 }),
			table.freeze({ species = "canyon_rare", count = 2, from = 0.6, to = 0.8 }),
			table.freeze({ species = "canyon_epic", count = 1, from = 0.8, to = 0.97 }),
		}),
		Potholes = table.freeze({
			Rows = 4,
			From = 0.095,
			To = 0.128,
			Width = 10,
			Depth = 4,
			Gap = 6,
		}),
		EdgeMargin = 24,
		RespawnShift = 20,
		Mud = table.freeze({
			Count = 3,
			From = 0.05,
			To = 0.95,
			Width = 30,
			Depth = 14,
		}),
		Rocks = table.freeze({
			Count = 10,
			From = 0.05,
			To = 0.95,
			MinSize = 6,
			MaxSize = 12,
			Height = 8,
		}),
		Wild = table.freeze({
			Count = 2,
			From = 0.2,
			To = 0.9,
			Species = "canyon_rare",
			Length = 70,
			Seconds = 8.75,
		}),
	}),
	-- Decision D44 of spec 003: the hazards of Canyon but the mud, as ice has none. The bones of the
	-- whale take its middle, so there are fewer rocks and its potholes lie past them.
	Frost = table.freeze({
		Length = 400,
		Color = Color3.fromRGB(220, 230, 240),
		Species = table.freeze({
			table.freeze({ species = "frost_common", count = 5, from = 0.2, to = 0.4 }),
			table.freeze({ species = "frost_uncommon", count = 3, from = 0.4, to = 0.6 }),
			table.freeze({ species = "frost_rare", count = 2, from = 0.6, to = 0.8 }),
			table.freeze({ species = "frost_epic", count = 1, from = 0.8, to = 0.97 }),
		}),
		Potholes = table.freeze({
			Rows = 4,
			From = 0.78,
			To = 0.88,
			Width = 10,
			Depth = 4,
			Gap = 6,
		}),
		EdgeMargin = 24,
		RespawnShift = 20,
		Rocks = table.freeze({
			Count = 5,
			From = 0.05,
			To = 0.95,
			MinSize = 6,
			MaxSize = 12,
			Height = 8,
		}),
		Wild = table.freeze({
			Count = 2,
			From = 0.2,
			To = 0.9,
			Species = "frost_rare",
			Length = 70,
			Seconds = 8.75,
		}),
	}),
	-- The hazards of Canyon (plan-s7.md of spec 003), with soft ash for mud and one wild beast more.
	Volcano = table.freeze({
		Length = 400,
		Color = Color3.fromRGB(122, 103, 106),
		Species = table.freeze({
			table.freeze({ species = "volcano_common", count = 5, from = 0.2, to = 0.4 }),
			table.freeze({ species = "volcano_uncommon", count = 3, from = 0.4, to = 0.6 }),
			table.freeze({ species = "volcano_rare", count = 2, from = 0.6, to = 0.8 }),
			table.freeze({ species = "volcano_epic", count = 1, from = 0.8, to = 0.97 }),
		}),
		Potholes = table.freeze({
			Rows = 4,
			From = 0.45,
			To = 0.55,
			Width = 10,
			Depth = 4,
			Gap = 6,
		}),
		EdgeMargin = 24,
		RespawnShift = 20,
		Mud = table.freeze({
			Count = 4,
			From = 0.05,
			To = 0.95,
			Width = 30,
			Depth = 14,
		}),
		Rocks = table.freeze({
			Count = 10,
			From = 0.05,
			To = 0.95,
			MinSize = 6,
			MaxSize = 12,
			Height = 8,
		}),
		Wild = table.freeze({
			Count = 3,
			From = 0.2,
			To = 0.9,
			Species = "volcano_rare",
			Length = 70,
			Seconds = 8.75,
		}),
	}),
}
table.freeze(Biomes)

return Biomes
