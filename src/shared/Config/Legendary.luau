--!strict
-- Legendary: when a Legendary beast appears and which ones there are (decision D81). One is alive
-- at a time, in a biome picked at random, somewhere between From and To of its strip.
local Beast = require(script.Parent.Parent.Types.Beast)

export type LegendaryConfig = {
	-- { shortest, longest } seconds between two Legendary beasts (spec).
	read SpawnEverySeconds: { number },
	-- Where it sleeps, as shares of its strip's length from the plaza.
	read From: number,
	read To: number,
	-- How long the announcement stays on screen.
	read AnnounceSeconds: number,
	-- At most one per biome; R001-T067 writes them, Rules/BeastRegistry reads them after
	-- Config/Beasts.
	read Species: { Beast.Species },
}

-- The Legendary species; empty until R001-T067.
local SPECIES: { Beast.Species } = {}
table.freeze(SPECIES)

local Legendary: LegendaryConfig = table.freeze({
	SpawnEverySeconds = table.freeze({ 600, 900 }),
	From = 0.85,
	To = 0.97,
	AnnounceSeconds = 6,
	Species = SPECIES,
})

return Legendary
