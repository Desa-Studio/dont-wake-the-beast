--!strict
-- Goals: what the player is asked to do next, in order, from the end of the tutorial to the third rebirth,
-- and what each one pays (spec 006). docs/balance.md says why they go in this order.
local Goal = require(script.Parent.Parent.Types.Goal)

export type GoalsConfig = {
	read List: { Goal.Goal },
	-- A goal pays what the pen makes in so many seconds, and no less than `RewardMin` coins.
	read RewardSeconds: number,
	read RewardMin: number,
}

-- The rebirths that take the Speed and the upgrades of the goals before them: whoever did one is past them.
local FIRST_REBIRTH = 1
local SECOND_REBIRTH = 2
-- The one after the cart of the second.
local CART_REBIRTH = 3

local List: { Goal.Goal } = {
	{ Id = "beasts4", Kind = "beasts", Need = 4, Place = "Beast", PassedAt = FIRST_REBIRTH },
	{ Id = "speed300", Kind = "speed", Need = 300, Place = "Treadmill", PassedAt = FIRST_REBIRTH },
	{ Id = "upgrades3", Kind = "upgrades", Need = 3, Place = "Upgrades", PassedAt = FIRST_REBIRTH },
	{
		Id = "speed1000",
		Kind = "speed",
		Need = 1000,
		Place = "Treadmill",
		PassedAt = FIRST_REBIRTH,
	},
	-- After that Speed: with less, the Epic of Meadow wakes up on the way home.
	{ Id = "epic", Kind = "epic", Need = 1, Place = "Beast", PassedAt = FIRST_REBIRTH },
	{ Id = "beasts8", Kind = "beasts", Need = 8, Place = "Beast", PassedAt = FIRST_REBIRTH },
	{ Id = "rebirth1", Kind = "rebirths", Need = 1, Place = "Rebirth" },
	{ Id = "swamp", Kind = "biome", Need = 1, Biome = "Swamp", Place = "Biomes" },
	-- The rebirth took the Speed, and the beasts of Swamp are too heavy without it.
	{ Id = "speed800", Kind = "speed", Need = 800, Place = "Treadmill", PassedAt = SECOND_REBIRTH },
	{ Id = "swampBeast", Kind = "beastOf", Need = 1, Biome = "Swamp", Place = "Beast" },
	{ Id = "rebirth2", Kind = "rebirths", Need = 2, Place = "Rebirth" },
	{ Id = "cart", Kind = "cart", Need = 1, Place = "Upgrades", PassedAt = CART_REBIRTH },
	{ Id = "canyon", Kind = "biome", Need = 1, Biome = "Canyon", Place = "Biomes" },
}
for _, goal in List do
	table.freeze(goal)
end
table.freeze(List)

local Goals: GoalsConfig = table.freeze({ List = List, RewardSeconds = 30, RewardMin = 50 })

return Goals
