--!strict
-- ShopRules: which step of the Speed ladder can be bought, what the passes multiply, how many
-- coins a pack or a leftover pays and which receipts a profile remembers (decisions D85, D86,
-- D88, D105 and D139).
local Shop = require(script.Parent.Parent.Config.Shop)
local Treadmill = require(script.Parent.Parent.Config.Treadmill)
local RebirthRules = require(script.Parent.RebirthRules)
local ShopTypes = require(script.Parent.Parent.Types.Shop)

type CoinPack = ShopTypes.CoinPack
type ProductKey = ShopTypes.ProductKey

-- Step n of the ladder is the product named after its multiplier: SpeedX2 is step 1.
local STEP_OF_KEY: { [string]: number } = {}
local KEY_OF_STEP: { ProductKey } = {}
for step = 1, #Treadmill.Ladder - 1 do
	-- Reason: ValidateProgress checks the ladder, and each of its steps is a ProductKey.
	local key = `SpeedX{Treadmill.Ladder[step + 1]}` :: any
	STEP_OF_KEY[key] = step
	KEY_OF_STEP[step] = key
end
table.freeze(STEP_OF_KEY)
table.freeze(KEY_OF_STEP)

-- The first step, x32, that costs at least what the smallest pack does.
local FIRST_STEP_WORTH_A_PACK = 5

local ShopRules = {}

-- The step the product `key` buys; nil when it is not a Speed product.
function ShopRules.stepOf(key: string): number?
	return STEP_OF_KEY[key]
end

-- The product that sells `step`; nil for a step the ladder lacks.
function ShopRules.keyOf(step: number): ProductKey?
	return KEY_OF_STEP[step]
end

-- Whether a player on `currentStep` can buy `step`: only the next one of the ladder.
function ShopRules.canBuyStep(currentStep: number, step: number): boolean
	return step == currentStep + 1 and step < #Treadmill.Ladder
end

-- What the treadmill gives is multiplied by at `step`. Throws on a step the ladder lacks.
function ShopRules.speedMultiplier(step: number): number
	local multiplier = Treadmill.Ladder[step + 1]
	if multiplier == nil then
		error(`ShopRules.speedMultiplier: unknown step {step}`, 2)
	end
	return multiplier
end

-- What the coins of the pen are multiplied by: the pass, and VIP on top of it.
function ShopRules.coinsMultiplier(has2x: boolean, hasVip: boolean): number
	local pass = if has2x then Shop.CoinsPass else 1
	local vip = if hasVip then 1 + Shop.VipCoinsBonus else 1
	return pass * vip
end

-- The greater of `floor` coins and what the pen makes in `seconds`.
local function production(coinsPerSecond: number, seconds: number, floor: number): number
	return math.max(floor, coinsPerSecond * seconds)
end

-- Whole coins, rounded down: the greater of the pack's Floor and `coinsPerSecond` x Seconds, and
-- never more than its Share of what the next rebirth costs. `rebirths` is how many the player
-- has; after the last one there is no cap.
function ShopRules.packCoins(pack: CoinPack, coinsPerSecond: number, rebirths: number): number
	local config = Shop.Packs[pack]
	local coins = production(coinsPerSecond, config.Seconds, config.Floor)
	local nextRebirth = RebirthRules.next(rebirths)
	if nextRebirth then
		coins = math.min(coins, nextRebirth.Coins * config.Share)
	end
	return math.floor(coins)
end

-- What a product with nothing to do pays: Config.Shop.Unused, and never more than the smallest
-- pack, so that buying what is of no use never beats buying coins.
function ShopRules.unusedCoins(coinsPerSecond: number, rebirths: number): number
	local coins = production(coinsPerSecond, Shop.Unused.Seconds, Shop.Unused.Floor)
	local bag = ShopRules.packCoins("CoinsSmall", coinsPerSecond, rebirths)
	return math.min(math.floor(coins), bag)
end

-- The pack whose coins a step the player already has pays; nil for a step cheaper than every pack,
-- which pays as a product with nothing to do. Throws on a step that is not sold.
function ShopRules.packForOwnedStep(step: number): CoinPack?
	if KEY_OF_STEP[step] == nil then
		error(`ShopRules.packForOwnedStep: unknown step {step}`, 2)
	end
	return if step >= FIRST_STEP_WORTH_A_PACK then "CoinsSmall" else nil
end

-- A copy of `ids` with `id` last, without the oldest ones past MaxPurchaseIds.
function ShopRules.remember(ids: { string }, id: string): { string }
	local kept = table.clone(ids)
	table.insert(kept, id)
	while #kept > Shop.MaxPurchaseIds do
		table.remove(kept, 1)
	end
	return kept
end

return ShopRules
