--!strict
-- Treadmill: how much Speed each level of the treadmill trains and what the Energy Drink costs
-- (decisions D71 and D72). The factors come from the spec; the rest are starting values.

-- One level of the treadmill; the level is the number of rebirths (decision D10).
export type TreadmillLevel = {
	-- Speed per second with no ladder step, no VIP and no Energy Drink.
	read SpeedPerSecond: number,
	-- What an Energy Drink costs at this level, in coins.
	read DrinkPrice: number,
}

-- The bubbles that come out while somebody trains (spec 009, line E). Popping them all speeds the training
-- up by Share at most; popping none takes nothing away.
export type Bubbles = {
	-- Seconds of training from one bubble to the next, and until the first.
	read Every: number,
	-- How long each one is on the screen, less than Every.
	read Seconds: number,
	-- What each gives: this share of the Speed trained in Every seconds, in whole Speed.
	read Share: number,
	-- One of every GoldenEvery is golden and gives GoldenShare instead (spec 012, AZ): with it, something out
	-- of the ordinary comes out at least every 40 seconds. What it gives of more, the others give of less.
	read GoldenEvery: number,
	read GoldenShare: number,
}

export type TreadmillConfig = {
	read Levels: { TreadmillLevel }, -- Levels[level + 1]
	-- What the steps of the shop's ladder multiply the gain by (decision D139); 1 is that of who bought none.
	read Ladder: { number },
	read VipFactor: number,
	read DrinkFactor: number,
	-- How long one Energy Drink lasts; another one bought adds this much to the one running.
	read DrinkSeconds: number,
	-- How often the server credits the Speed of every player who trains.
	read TickSeconds: number,
	-- Studs the treadmill's rectangle grows on each side, to get on it and to stay on it.
	read MountReach: number,
	-- Who trains gets off by walking for WalkOffSeconds without letting go; less is a touch of the
	-- controls. WalkOffPush is what HumanoidEvents.pushOf has to reach to count as walking. It does
	-- not tell a light push from a strong one: the engine gave 1 for a push of 0.6 too.
	read WalkOffPush: number,
	read WalkOffSeconds: number,
	read Bubbles: Bubbles,
}

local Treadmill: TreadmillConfig = table.freeze({
	Levels = table.freeze({
		table.freeze({ SpeedPerSecond = 5, DrinkPrice = 2000 }),
		table.freeze({ SpeedPerSecond = 8, DrinkPrice = 15000 }),
		table.freeze({ SpeedPerSecond = 12, DrinkPrice = 50000 }),
		table.freeze({ SpeedPerSecond = 18, DrinkPrice = 150000 }),
		table.freeze({ SpeedPerSecond = 27, DrinkPrice = 400000 }),
		table.freeze({ SpeedPerSecond = 40, DrinkPrice = 1000000 }),
		table.freeze({ SpeedPerSecond = 60, DrinkPrice = 2500000 }),
		table.freeze({ SpeedPerSecond = 90, DrinkPrice = 6000000 }),
		table.freeze({ SpeedPerSecond = 135, DrinkPrice = 14000000 }),
		table.freeze({ SpeedPerSecond = 200, DrinkPrice = 32000000 }),
		table.freeze({ SpeedPerSecond = 300, DrinkPrice = 80000000 }),
	}),
	Ladder = table.freeze({ 1, 2, 4, 8, 16, 32, 64, 128, 256 }),
	VipFactor = 1.1,
	DrinkFactor = 2,
	DrinkSeconds = 300,
	TickSeconds = 1,
	MountReach = 2,
	WalkOffPush = 0.5,
	WalkOffSeconds = 0.25,
	-- All of them popped: 4 × 0.1075 + 0.32 of five times Every seconds, 15 %.
	Bubbles = table.freeze({
		Every = 7,
		Seconds = 5,
		Share = 0.1075,
		GoldenEvery = 5,
		GoldenShare = 0.32,
	}),
})

return Treadmill
