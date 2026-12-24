--!strict
-- Wonders: what the HUD says of the beasts worth running for (spec 007, J4). The `%s` are the mutation, the
-- name of the species and the biome.

return table.freeze({
	-- One line, for a Crystal.
	Sleeps = "A %s %s is sleeping in %s!",
	-- Large, with its line under it, for a Shadow.
	Title = "%s %s",
	Where = "It sleeps in %s!",
	StarFalls = "A star is falling on %s!",
	-- What the star made: the mutation and the species.
	StarMade = "The star made a %s %s!",
})
