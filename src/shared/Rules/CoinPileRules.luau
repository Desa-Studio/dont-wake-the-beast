--!strict
-- CoinPileRules: how many coins a pen draws for the coins on it, and how big each one is (D14).
local Economy = require(script.Parent.Parent.Config.Economy)

-- What a pen draws: `count` coins, each `scale` times its size.
export type Pile = { read count: number, read scale: number }

local CoinPileRules = {}

-- The pile for `value` coins: none under one coin; then one per CoinsPerDrawnCoin, up to
-- MaxDrawnCoins. Past what MaxDrawnCoins coins stand for, each grows by CoinScaleStep per power
-- of 10, up to MaxCoinScale.
function CoinPileRules.pile(value: number): Pile
	if not (value >= 1) then
		return table.freeze({ count = 0, scale = 1 })
	end
	local full = Economy.MaxDrawnCoins * Economy.CoinsPerDrawnCoin
	local count = math.min(Economy.MaxDrawnCoins, math.ceil(value / Economy.CoinsPerDrawnCoin))
	local grown = 1 + Economy.CoinScaleStep * math.log10(math.max(1, value / full))
	return table.freeze({ count = count, scale = math.clamp(grown, 1, Economy.MaxCoinScale) })
end

return CoinPileRules
