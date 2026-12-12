--!strict
-- Beasts: the species catalog. Every number here is data, not code.
local Beast = require(script.Parent.Parent.Types.Beast)

-- Provisional: weight, sleepDrain, cageDamage and coinsPerSecond are starting values
-- until the sprint 2 balance pass.
local meadowCommon: Beast.Species = {
	id = "meadow_common",
	name = "Meadow Snoozer",
	biome = "Meadow",
	rarity = "Common",
	weight = 10,
	sleepDrain = 2,
	cageDamage = 5,
	coinsPerSecond = 1,
}
table.freeze(meadowCommon)

local Beasts: { Beast.Species } = { meadowCommon }
table.freeze(Beasts)

return Beasts
