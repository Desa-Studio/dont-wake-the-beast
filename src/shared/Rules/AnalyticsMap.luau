--!strict
-- AnalyticsMap: which event of the analytics each thing that happens in the game becomes (decision
-- D91). Its names are what the dashboards of Roblox keep: a renamed one starts from nothing.
local Analytics = require(script.Parent.Parent.Types.Analytics)
local Economy = require(script.Parent.Parent.Types.Economy)
local Trip = require(script.Parent.Parent.Types.Trip)

type Event = Analytics.Event
type CoinRow = {
	read flow: "Source" | "Sink",
	read transaction: "Gameplay" | "Shop" | "IAP",
	read sku: string,
}

-- The marks of the first session's funnel: entering, and each step of the tutorial done.
local STEPS: { string } = { "Start", "Capture", "Deliver", "Collect", "Train", "Rare", "Upgrade" }
table.freeze(STEPS)

-- How the coins of each reason show in the economy. `dev` has no row: trial coins are not the
-- game's.
local COINS: { [string]: CoinRow } = {
	collect = { flow = "Source", transaction = "Gameplay", sku = "Collect" },
	sell = { flow = "Source", transaction = "Gameplay", sku = "SellBeast" },
	collection = { flow = "Source", transaction = "Gameplay", sku = "CollectionReward" },
	goal = { flow = "Source", transaction = "Gameplay", sku = "Goal" },
	gift = { flow = "Source", transaction = "Gameplay", sku = "GiftCode" },
	giant = { flow = "Source", transaction = "Gameplay", sku = "Giant" },
	close = { flow = "Source", transaction = "Gameplay", sku = "JustInTime" },
	help = { flow = "Source", transaction = "Gameplay", sku = "Help" },
	purchase = { flow = "Source", transaction = "IAP", sku = "CoinPack" },
	upgrade = { flow = "Sink", transaction = "Shop", sku = "Upgrade" },
	drink = { flow = "Sink", transaction = "Shop", sku = "EnergyDrink" },
	biome = { flow = "Sink", transaction = "Shop", sku = "Biome" },
	repair = { flow = "Sink", transaction = "Shop", sku = "CartRepair" },
	peddler = { flow = "Sink", transaction = "Shop", sku = "Peddler" },
	peddlerDrink = { flow = "Sink", transaction = "Shop", sku = "Peddler" },
	rebirth = { flow = "Sink", transaction = "Gameplay", sku = "Rebirth" },
}
table.freeze(COINS)

local AnalyticsMap = {}

-- The mark of a player with `done` steps of the tutorial done: from 0, Start, to 6, Upgrade.
-- Throws for any other number.
function AnalyticsMap.step(done: number): Event
	local name = STEPS[done + 1]
	if name == nil then
		error(`AnalyticsMap.step: no step for {done} done`, 2)
	end
	return { kind = "step", step = done + 1, name = name }
end

-- The coins that came in or went out for `reason`, with the balance they left. nil for a reason
-- that is not logged ("dev") and for a change of 0.
function AnalyticsMap.economy(reason: Economy.CoinReason, delta: number, balance: number): Event?
	local row = COINS[reason]
	if row == nil or delta == 0 then
		return nil
	end
	return {
		kind = "economy",
		flow = row.flow,
		amount = math.abs(delta),
		balance = balance,
		transaction = row.transaction,
		sku = row.sku,
	}
end

-- A trip that ended, how and in which biome.
function AnalyticsMap.tripEnd(reason: Trip.EndReason, biome: string): Event
	return { kind = "custom", name = "TripEnd", value = 1, fields = { reason, biome } }
end

-- A carried beast that woke up and got away, and in which biome.
function AnalyticsMap.breakout(biome: string): Event
	return { kind = "custom", name = "Breakout", value = 1, fields = { biome } }
end

-- A rebirth, with how many the player has now.
function AnalyticsMap.rebirth(number: number): Event
	return { kind = "custom", name = "Rebirth", value = number, fields = { tostring(number) } }
end

return AnalyticsMap
