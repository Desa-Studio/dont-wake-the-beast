--!strict
-- AnalyticsMap: which event of the analytics each thing that happens in the game becomes (decision
-- D91; the habits, spec 011, AD). docs/primer-dia.md says which question each one answers. Its names are what the dashboards of Roblox keep: a renamed one starts from nothing.
local Analytics = require(script.Parent.Parent.Types.Analytics)
local Economy = require(script.Parent.Parent.Types.Economy)
local GoalTypes = require(script.Parent.Parent.Types.Goal)
local Peddler = require(script.Parent.Parent.Types.Peddler)
local Trip = require(script.Parent.Parent.Types.Trip)

type Event = Analytics.Event
type CoinRow = {
	read flow: "Source" | "Sink",
	read transaction: "Gameplay" | "Shop" | "IAP",
	read sku: string,
}

-- The marks of the first session's funnel: entering, and each step of the tutorial done.
local STEPS: { string } =
	{ "Start", "Capture", "Deliver", "Collect", "Uncommon", "Train", "Rare", "Upgrade" }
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
	mother = { flow = "Source", transaction = "Gameplay", sku = "Mother" },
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

-- What our own events are worth, by name; those that are not here are usual.
local WORTHS: { [string]: Analytics.Worth } = {
	StepSeconds = "Key",
	Left = "Key",
	Mother = "Key",
	Rebirth = "Key",
	Breakout = "Key",
	Bed = "Spare",
	Training = "Spare",
}
table.freeze(WORTHS)

-- The dreams of a player are told one by one up to this one, whose length is that of all the next.
local LAST_DREAM = 3
-- The hits of a trip are told one by one under this many: what matters is how many trips had none, or few.
local MOST_HITS = 5
-- From which share of the bubbles of a training on a player popped most of them.
local MOST_BUBBLES = 0.5

local AnalyticsMap = {}

-- The name of the mark of a player with `done` steps of the tutorial done. Throws for a number there is not.
local function markOf(done: number): string
	local name = STEPS[done + 1]
	if name == nil then
		error(`AnalyticsMap: no step for {done} done`, 3)
	end
	return name
end

-- A custom event of ours that counts one.
local function counted(name: string, fields: { string }): Event
	return { kind = "custom", name = name, value = 1, fields = fields }
end

-- The mark of a player with `done` steps of the tutorial done: from 0, Start, to 6, Upgrade.
-- Throws for any other number.
function AnalyticsMap.step(done: number): Event
	return { kind = "step", step = done + 1, name = markOf(done) }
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

-- A trip that ended, how, in which biome and how many times something hit it: one by one up to MOST_HITS, which is
-- that many or more.
function AnalyticsMap.tripEnd(reason: Trip.EndReason, biome: string, hits: number): Event
	local count = if hits < MOST_HITS then tostring(hits) else `{MOST_HITS}+`
	return counted("TripEnd", { reason, biome, count })
end

-- A carried beast that woke up and got away, and in which biome.
function AnalyticsMap.breakout(biome: string): Event
	return counted("Breakout", { biome })
end

-- A rebirth, with how many the player has now.
function AnalyticsMap.rebirth(number: number): Event
	return { kind = "custom", name = "Rebirth", value = number, fields = { tostring(number) } }
end

-- How many seconds after they saw the game a new player had `done` steps of the tutorial done. Throws for a number of
-- steps there is not.
function AnalyticsMap.stepSeconds(done: number, seconds: number): Event
	local name = markOf(done)
	return { kind = "custom", name = "StepSeconds", value = math.round(seconds), fields = { name } }
end

-- How far a player got: the last step done of the tutorial while they have some left, then their rebirths, and None
-- without a profile.
function AnalyticsMap.stageOf(tutorialStep: number?, rebirths: number?): string
	if tutorialStep == nil then
		return "None"
	end
	return if tutorialStep + 1 < #STEPS then STEPS[tutorialStep + 1] else `Rebirth{rebirths or 0}`
end

-- A player who left `seconds` after they came, what they were at and how far they got (`stageOf`).
function AnalyticsMap.left(at: Analytics.LeftAt, stage: string, seconds: number): Event
	return { kind = "custom", name = "Left", value = math.round(seconds), fields = { at, stage } }
end

-- A mother who stopped running after a player, how it went and in which biome.
function AnalyticsMap.mother(how: Trip.GuardEnd, biome: string, isFirst: boolean): Event
	return counted("Mother", { how, biome, if isFirst then "First" else "Later" })
end

-- What a player did with the Dream Bed in their dream number `dream`.
function AnalyticsMap.bed(use: Economy.BedUse, dream: number): Event
	return counted(
		"Bed",
		{ use, if dream < LAST_DREAM then `Dream{dream}` else `Dream{LAST_DREAM}+` }
	)
end

-- A player who went up to the night peddler while he sold, once per visit.
function AnalyticsMap.samNear(): Event
	return counted("Sam", { "Near" })
end

-- Something a player bought from him. What it cost is in the economy.
function AnalyticsMap.samBought(goods: Peddler.Goods): Event
	return counted("Sam", { "Bought", goods })
end

-- A goal a player was paid, which is `goal`: number `number` of the `ordered` ones that come one after the other is a
-- step of the funnel of the goals.
function AnalyticsMap.goal(goal: GoalTypes.Goal, number: number, ordered: number): Event
	if number <= ordered then
		return { kind = "funnel", funnel = "Goals", step = number, name = goal.Id }
	end
	return counted(
		"Goal",
		{ if goal.Kind == "errand" and goal.After == nil then "Errand" else "Big", goal.Id }
	)
end

-- A training of `seconds` in which a player popped `popped` of the `out` bubbles that came out, or nil when none did.
function AnalyticsMap.training(seconds: number, popped: number, out: number): Event?
	if out < 1 then
		return nil
	end
	local share = popped / out
	local how = if popped == 0 then "None" elseif share >= MOST_BUBBLES then "Most" else "Some"
	return { kind = "custom", name = "Training", value = math.round(seconds), fields = { how } }
end

-- What `event` is worth when its player sends too many.
function AnalyticsMap.worthOf(event: Event): Analytics.Worth
	if event.kind == "custom" then
		return WORTHS[event.name] or "Usual"
	end
	return if event.kind == "economy" then "Usual" else "Key"
end

return AnalyticsMap
