--!strict
-- Economy: the pen, the coins it makes and how they are drawn and collected (decisions D62, D63).

export type EconomyConfig = {
	-- How many beasts the pen holds with no upgrade, and with Pen at its last level.
	read PenStart: number,
	read PenMax: number,
	-- The most seconds of absence the pen makes coins for.
	read OfflineCapSeconds: number,
	-- The most an absence pays: this share of what the next rebirth costs, or OfflineFloorSeconds of the
	-- pen where that is more.
	read OfflineShare: number,
	read OfflineFloorSeconds: number,
	-- Who was away for less than this is not welcomed back: their connection fell, or they changed server.
	read WelcomeSeconds: number,
	-- How long the welcome waits, at most, for the passes that may add to what it says.
	read WelcomeWaitSeconds: number,
	-- Selling a beast pays this many seconds of what the beast itself makes.
	read SellSeconds: number,
	-- How many coins are drawn on a pen at most, and how many coins each one is worth until then.
	read MaxDrawnCoins: number,
	read CoinsPerDrawnCoin: number,
	-- How much each drawn coin grows per power of 10 above MaxDrawnCoins · CoinsPerDrawnCoin
	-- coins, and the most it grows.
	read CoinScaleStep: number,
	read MaxCoinScale: number,
	-- How often, at most, a player who stays on their plate collects again.
	read CollectEverySeconds: number,
	-- How often Pen brings the coins left on the pen and when they were settled up to date in the
	-- profile, so a server that stops without closing loses no more than this.
	read CheckpointSeconds: number,
	-- The most Calm charges a player can have, Calm Kit included (spec: "up to 5").
	read CalmChargesMax: number,
}

-- PenStart, PenMax, OfflineCapSeconds, SellSeconds, MaxDrawnCoins and CalmChargesMax come from the
-- spec; the rest are starting values that docs/balance.md keeps.
local Economy: EconomyConfig = table.freeze({
	PenStart = 10,
	PenMax = 30,
	OfflineCapSeconds = 7200,
	OfflineShare = 0.5,
	OfflineFloorSeconds = 180,
	WelcomeSeconds = 900,
	WelcomeWaitSeconds = 4,
	SellSeconds = 60,
	MaxDrawnCoins = 20,
	CoinsPerDrawnCoin = 10,
	CoinScaleStep = 0.5,
	MaxCoinScale = 3,
	CollectEverySeconds = 0.5,
	CheckpointSeconds = 60,
	CalmChargesMax = 5,
})

return Economy
