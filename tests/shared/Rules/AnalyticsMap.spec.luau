--!strict
-- Tests for AnalyticsMap: which event each thing that happens in the game becomes (decision D91).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local AnalyticsMap = require(ReplicatedStorage.Shared.Rules.AnalyticsMap)
local Analytics = require(ReplicatedStorage.Shared.Types.Analytics)
local Economy = require(ReplicatedStorage.Shared.Types.Economy)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Row = { reason: Economy.CoinReason, flow: string, transaction: string, sku: string }

-- The table of the plan: every reason of Wallet but `dev`.
local ROWS: { Row } = {
	{ reason = "collect", flow = "Source", transaction = "Gameplay", sku = "Collect" },
	{ reason = "sell", flow = "Source", transaction = "Gameplay", sku = "SellBeast" },
	{ reason = "collection", flow = "Source", transaction = "Gameplay", sku = "CollectionReward" },
	{ reason = "goal", flow = "Source", transaction = "Gameplay", sku = "Goal" },
	{ reason = "giant", flow = "Source", transaction = "Gameplay", sku = "Giant" },
	{ reason = "close", flow = "Source", transaction = "Gameplay", sku = "JustInTime" },
	{ reason = "mother", flow = "Source", transaction = "Gameplay", sku = "Mother" },
	{ reason = "peddler", flow = "Sink", transaction = "Shop", sku = "Peddler" },
	{ reason = "gift", flow = "Source", transaction = "Gameplay", sku = "GiftCode" },
	{ reason = "help", flow = "Source", transaction = "Gameplay", sku = "Help" },
	{ reason = "purchase", flow = "Source", transaction = "IAP", sku = "CoinPack" },
	{ reason = "upgrade", flow = "Sink", transaction = "Shop", sku = "Upgrade" },
	{ reason = "drink", flow = "Sink", transaction = "Shop", sku = "EnergyDrink" },
	{ reason = "biome", flow = "Sink", transaction = "Shop", sku = "Biome" },
	{ reason = "repair", flow = "Sink", transaction = "Shop", sku = "CartRepair" },
	{ reason = "peddlerDrink", flow = "Sink", transaction = "Shop", sku = "Peddler" },
	{ reason = "rebirth", flow = "Sink", transaction = "Gameplay", sku = "Rebirth" },
}

-- The change of a reason as Wallet reports it: below 0 when the coins go out.
local function deltaOf(row: Row): number
	return if row.flow == "Sink" then -250 else 250
end

describe("AnalyticsMap.economy", function()
	it("maps every coin reason", function()
		for _, row in ROWS do
			expect(AnalyticsMap.economy(row.reason, deltaOf(row), 900)).toEqual({
				kind = "economy",
				flow = row.flow,
				amount = 250,
				balance = 900,
				transaction = row.transaction,
				sku = row.sku,
			})
		end
	end)

	it("has a row for every reason why coins change, but for those of DevTools", function()
		local missing: { string } = {}
		-- Reason: a dictionary loses the type of its keys as it is walked.
		for reason in Economy.CoinReasons :: { [any]: boolean } do
			if AnalyticsMap.economy(reason, 1, 1) == nil then
				table.insert(missing, reason)
			end
		end
		expect(missing).toEqual({ "dev" })
	end)

	it("logs nothing for the coins of DevTools", function()
		expect(AnalyticsMap.economy("dev", 10000, 10000)).toBeNil()
	end)

	it("never sends a negative amount", function()
		for _, row in ROWS do
			for _, delta in { -40, 40 } do
				local event = AnalyticsMap.economy(row.reason, delta, 0)
				assert(event and event.kind == "economy", "expected an economy event")
				expect(event.amount).toBe(40)
			end
			-- A rebirth with nothing saved up moves no coin.
			expect(AnalyticsMap.economy(row.reason, 0, 0)).toBeNil()
		end
	end)
end)

describe("AnalyticsMap", function()
	it("numbers the funnel from Start to Upgrade", function()
		local names =
			{ "Start", "Capture", "Deliver", "Collect", "Uncommon", "Train", "Rare", "Upgrade" }
		for index, name in names do
			expect(AnalyticsMap.step(index - 1)).toEqual({
				kind = "step",
				step = index,
				name = name,
			})
		end
		for _, done in { -1, 8 } do
			expect(function()
				AnalyticsMap.step(done)
			end).toThrow("no step")
		end
	end)

	it("sends every field as text", function()
		local events: { Analytics.Event } = {
			AnalyticsMap.tripEnd("lost", "Swamp", 0),
			AnalyticsMap.breakout("Meadow"),
			AnalyticsMap.rebirth(3),
			AnalyticsMap.mother("Caught", "Meadow", true),
			AnalyticsMap.bed("Tucked", 1),
			AnalyticsMap.bed("Woke", 7),
			AnalyticsMap.samNear(),
			AnalyticsMap.samBought("Drink"),
		}

		expect(events).toEqual({
			{ kind = "custom", name = "TripEnd", value = 1, fields = { "lost", "Swamp", "0" } },
			{ kind = "custom", name = "Breakout", value = 1, fields = { "Meadow" } },
			{ kind = "custom", name = "Rebirth", value = 3, fields = { "3" } },
			{
				kind = "custom",
				name = "Mother",
				value = 1,
				fields = { "Caught", "Meadow", "First" },
			},
			{ kind = "custom", name = "Bed", value = 1, fields = { "Tucked", "Dream1" } },
			{ kind = "custom", name = "Bed", value = 1, fields = { "Woke", "Dream3+" } },
			{ kind = "custom", name = "Sam", value = 1, fields = { "Near" } },
			{ kind = "custom", name = "Sam", value = 1, fields = { "Bought", "Drink" } },
		})
	end)
end)

describe("AnalyticsMap.tripEnd", function()
	it("tells the hits one by one, and those of a very bad trip together", function()
		local told = {}
		for _, hits in { 0, 1, 4, 5, 23 } do
			local event = AnalyticsMap.tripEnd("delivered", "Volcano", hits)
			table.insert(told, if event.kind == "custom" then event.fields[3] else "?")
		end
		expect(told).toEqual({ "0", "1", "4", "5+", "5+" })
	end)
end)

describe("AnalyticsMap.worthOf", function()
	it("keeps for last what answers the first questions of the first day", function()
		local sale = assert(AnalyticsMap.economy("sell", 5, 5), "expected an event")
		local training = assert(AnalyticsMap.training(30, 0, 4), "expected an event")
		local worths = {}
		for _, event in
			{
				AnalyticsMap.step(1),
				AnalyticsMap.stepSeconds(1, 20),
				AnalyticsMap.left("Walking", "Capture", 60),
				AnalyticsMap.mother("Caught", "Meadow", true),
				AnalyticsMap.tripEnd("lost", "Meadow", 2),
				sale,
				AnalyticsMap.bed("Roused", 1),
				training,
			}
		do
			table.insert(worths, AnalyticsMap.worthOf(event))
		end
		expect(worths).toEqual({
			"Key",
			"Key",
			"Key",
			"Key",
			"Usual",
			"Usual",
			"Spare",
			"Spare",
		})
	end)
end)
