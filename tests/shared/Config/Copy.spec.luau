--!strict
-- Tests for Copy: every refusal of the server has words, and a button says its thing in a few.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local RefusalCodes = require(ReplicatedStorage.Shared.Infra.Net.RefusalCodes)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Words = require(ReplicatedStorage.Tests.client.Words)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The group of Copy.Refusals that answers for each action. One of COMMON says nothing of its own.
local COMMON = "Common"
local GROUPS: { [string]: string } = {
	Ping = COMMON,
	CaptureStart = "Capture",
	CaptureFinish = "Capture",
	CaptureCancel = COMMON,
	CalmStart = "Calm",
	CalmCancel = COMMON,
	SprintSet = COMMON,
	SellBeast = "Economy",
	ResolveFullPen = "Economy",
	DreamBed = "Economy",
	BuyUpgrade = "Economy",
	TreadmillMount = "Progress",
	TreadmillDismount = COMMON,
	PopBubble = "Progress",
	BuyEnergyDrink = "Progress",
	Rebirth = "Progress",
	CartTakeOut = "Cart",
	CartPark = "Cart",
	CartRepair = "Cart",
	BuyBiome = "Biomes",
	BuyProduct = "Shop",
	BuyPass = "Shop",
	SecondChanceRequest = "Shop",
	SecondChanceDecline = "Shop",
	PromptClosed = COMMON,
	ClaimCollectionReward = "Collection",
	ClaimSpeciesReward = "Collection",
	SetSettings = COMMON,
	ClaimGoal = "Goals",
	RedeemCode = "Codes",
	SetCompanion = "Economy",
	GiantCalm = "Giant",
	BuyFromPeddler = "Peddler",
}
table.freeze(GROUPS)
local MOST_LETTERS = 24
-- As long as a price in Robux gets.
local ROBUX = "\u{E002}"

-- Those of the gift codes and the friends.
local REWARDS = table.freeze({
	Copy.Rewards.Title,
	Copy.Rewards.Redeem,
	Copy.Rewards.Checking,
	Copy.Rewards.Invite,
	Copy.Rewards.FriendTitle,
	-- And those of the Dream Bed.
	Copy.Dreams.Grow,
	Copy.Dreams.Going,
	Copy.Dreams.Wake,
	Copy.Dreams.Sure,
	Copy.Dreams.Waking,
})

-- Adds to `texts` what the line of the goals says.
local function addGoals(texts: { string })
	for _, goals in { Copy.Goals.List, Copy.Goals.Visit } do
		for _, text in goals do
			table.insert(texts, text)
		end
	end
end

-- What every button of the HUD and those that open a panel may say, with the longest of what goes in it.
local function buttonTexts(): { string }
	local Hud, Panels = Copy.Hud, Copy.Panels
	local texts = {
		Hud.Capture,
		Hud.Locked,
		string.format(Hud.Calm, 10),
		string.format(Hud.Help, 10),
		Hud.Sprint,
		Hud.Cart.Take.Button,
		Hud.Cart.Park.Button,
		Hud.Barrier.Tile,
		Hud.Chance.Button,
		Hud.Chance.Test,
		Hud.Chance.Waiting,
		string.format(Hud.Chance.Priced, ROBUX, "1,999"),
		Hud.Panels.Pen,
		Hud.Panels.Upgrades,
		Hud.Panels.Rebirth,
		Hud.Panels.Shop,
		Copy.Giant.Button,
		Copy.Giant.Holding,
		Panels.Biomes,
		Panels.Index,
		Panels.More,
		Panels.Settings,
		string.format(Copy.Goals.Claim, "999.9M"),
		Copy.Goals.Waiting,
		Copy.Goals.CanRebirth,
		Copy.Companions.Follow,
		Copy.Companions.Following,
		Copy.Companions.Waiting,
		string.format(Copy.Home.Training.Left, "1,250,000"),
		Copy.Home.Training.Rebirth,
		Copy.Home.Training.GetIt,
	}
	table.move(REWARDS, 1, #REWARDS, #texts + 1, texts)
	addGoals(texts)
	for _, cart in Carts.Carts do
		table.insert(texts, string.format(Hud.Cart.Repair, Format.thousands(cart.RepairPrice)))
	end
	for biome, price in BiomePrices do
		local coins = Format.price(price)
		table.insert(texts, string.format(Hud.Barrier.Ready, biome, coins))
		table.insert(texts, string.format(Hud.Barrier.Poor, biome, coins))
		table.insert(texts, string.format(Hud.Barrier.Previous, biome))
	end
	return texts
end

-- The Id of every goal but those that visit a giant, whose words are in Goals.Visit.
local function goalIds(): { [string]: boolean }
	local ids = {}
	for _, goals in { Goals.List, Goals.Big, Goals.Errands } do
		for _, goal in goals do
			ids[goal.Id] = if goal.Task ~= "visit" then true else nil
		end
	end
	return ids
end

describe("Copy", function()
	it("has words for every refusal of the server", function()
		local silent = {}
		for action, codes in RefusalCodes.byAction do
			local group = Copy.Refusals[GROUPS[action] or ""]
			if group == nil then
				table.insert(silent, `{action} has no group`)
				continue
			end
			for _, code in codes do
				if (group[code] or Copy.Refusals.Common[code] or "") == "" then
					table.insert(silent, `{action} {code}`)
				end
			end
		end

		expect(silent).toEqual({})
	end)

	it("has words for every goal and no words for a goal that is not there", function()
		local ids, texts = goalIds(), {}
		for id in Copy.Goals.List do
			texts[id] = true
		end
		expect(texts).toEqual(ids)
	end)

	it("names no biome where any may be the one that is missing", function()
		for _, biome in WorldLayout.biomes() do
			for _, texts in Copy.Refusals do
				for _, text in texts do
					expect(string.find(text, biome, 1, true)).toBeNil()
				end
			end
		end
	end)

	it("keeps every button text under 24 characters", function()
		local long = {}
		for _, text in buttonTexts() do
			if (utf8.len(text) or 0) >= MOST_LETTERS then
				table.insert(long, text)
			end
		end
		expect(long).toEqual({})
	end)
end)

describe("Copy.Goals.Visit", function()
	it("sends to visit each giant there is to visit, by the name the giant has", function()
		local visits = {}
		for name, text in Copy.Goals.Visit do
			visits[name] = string.find(text, `the {Copy.Giant.Names[name]}!`, 1, true) ~= nil
		end
		local expected = {}
		for _, name in Goals.Visits do
			expected[name] = true
		end
		expect(visits).toEqual(expected)
	end)

	it("has the article of each giant in Spanish and Portuguese", function()
		expect(Words.of("es", "Visit the Bull!")).toBe("¡Visita al Toro!")
		expect(Words.of("pt", "Visit the Bull!")).toBe("Visite o Touro!")
		for _, text in Copy.Goals.Visit do
			expect(Words.of("es", text)).never.toBe(text)
			expect(Words.of("pt", text)).never.toBe(text)
		end
	end)
end)
