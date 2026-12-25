--!strict
-- Pajamas: the starry pajamas a player earns with their first rebirth (spec 012, AL). Lengths are studs, times
-- are seconds and turns are degrees.

export type PajamasConfig = {
	-- The attribute of the Player that tells every client who wears them.
	read Attribute: string,
	-- How many rebirths earn them.
	read Rebirths: number,
}

local Pajamas: PajamasConfig = table.freeze({
	Attribute = "Pajamas",
	Rebirths = 1,
})

return Pajamas
