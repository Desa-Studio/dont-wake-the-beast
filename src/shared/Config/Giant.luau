--!strict
-- Giant: when a sleeping giant of the map begins to wake up, which ones do, where the players calm it and
-- what that asks for and gives (spec 007, G1). Rules/GiantRules reads it.

export type Place = {
	-- The piece of Config/MapPieces with its head: near it, a player calms it.
	read Piece: string,
	-- The biome a player needs open to get to it; nil for one that everybody reaches.
	read Biome: string?,
	-- Where the lights stand, on the ground: x and z.
	read Spots: { Vector2 },
}

export type GiantConfig = {
	-- It is this many nights from one to the next, and it begins so long after the dawn of that night.
	read EveryNights: number,
	read AfterDawnSeconds: number,
	-- The warning, the most it takes to wake up and what its ending lasts.
	read StirSeconds: number,
	read WakeSeconds: number,
	read EndSeconds: number,
	-- How long its eye takes to shut once it is calm, and how long its nose itches before it sneezes.
	read ShutSeconds: number,
	read SneezeSeconds: number,
	-- The seconds of calm that put it back to sleep: those of one player and those each other one adds.
	read GoalSeconds: number,
	read GoalPerPlayer: number,
	-- How far from a light, and from its head, a player calms it, in studs.
	read SpotRadius: number,
	read HeadReach: number,
	-- A giant far away wakes up only if everybody gets there from the plaza, walking, in this long.
	read TravelSeconds: number,
	-- A player is sent to one from where they are only if they get there in time: their way is so many times the
	-- straight line, and it takes them so long to stop and begin.
	read WayTimes: number,
	read SettleSeconds: number,
	-- Who helped for this long is paid what their pen makes in RewardSeconds, and no less than RewardMin.
	read HelpSeconds: number,
	read RewardSeconds: number,
	read RewardMin: number,
	-- How long no bar falls by itself once it is calmed.
	read DeepSleepSeconds: number,
	-- How often the clients hear how the bar goes, at most.
	read TellSeconds: number,
	read Order: { string },
	read Places: { [string]: Place },
}

-- Six lights in an arc in front of a giant that lies past the wall of its stage: `side` is -1 on the west
-- and 1 on the east, and `z` where its head is.
local function arc(side: number, z: number): { Vector2 }
	return table.freeze({
		Vector2.new(side * 78, z + 34),
		Vector2.new(side * 64, z + 22),
		Vector2.new(side * 57, z + 8),
		Vector2.new(side * 57, z - 8),
		Vector2.new(side * 64, z - 22),
		Vector2.new(side * 78, z - 34),
	})
end

local PLACES: { [string]: Place } = {
	-- On the plaza, clear of the mouths of the plots, where its face shows over the pens.
	Tortoise = table.freeze({
		Piece = "Tortoise",
		Spots = table.freeze({
			Vector2.new(-92, -10),
			Vector2.new(-46, -10),
			Vector2.new(0, -10),
			Vector2.new(46, -10),
			Vector2.new(-60, -36),
			Vector2.new(20, -36),
		}),
	}),
	-- Everybody has Meadow open.
	Bull = table.freeze({ Piece = "Bull", Spots = arc(-1, -284) }),
	Crocodile = table.freeze({
		Piece = "CrocodileHead",
		Biome = "Swamp",
		Spots = arc(1, -612),
	}),
	Dragon = table.freeze({ Piece = "DragonHead", Biome = "Canyon", Spots = arc(-1, -1198) }),
	PolarBear = table.freeze({ Piece = "PolarBear", Biome = "Frost", Spots = arc(-1, -1462) }),
	Salamander = table.freeze({ Piece = "Salamander", Biome = "Volcano", Spots = arc(1, -1852) }),
}
table.freeze(PLACES)

local Giant: GiantConfig = table.freeze({
	EveryNights = 6,
	AfterDawnSeconds = 120,
	StirSeconds = 15,
	WakeSeconds = 60,
	EndSeconds = 15,
	ShutSeconds = 2,
	SneezeSeconds = 1.2,
	GoalSeconds = 25,
	GoalPerPlayer = 10,
	SpotRadius = 7,
	HeadReach = 24,
	TravelSeconds = 45,
	WayTimes = 1.25,
	SettleSeconds = 3,
	HelpSeconds = 5,
	RewardSeconds = 90,
	RewardMin = 150,
	DeepSleepSeconds = 60,
	TellSeconds = 0.5,
	Order = table.freeze({
		"Tortoise",
		"Bull",
		"Crocodile",
		"Dragon",
		"PolarBear",
		"Salamander",
	}),
	Places = PLACES,
})

return Giant
