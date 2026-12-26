--!strict
-- Tests for ValidateShop: the checks of the shop, the escape window and the tutorial before the
-- server starts (decisions D85, D88, D89, D90 and D105).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local Tutorial = require(ReplicatedStorage.Shared.Config.Tutorial)
local ValidateProgress = require(ReplicatedStorage.Shared.Config.ValidateProgress)
local ValidateShop = require(ReplicatedStorage.Shared.Config.ValidateShop)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Config = ReplicatedStorage.Shared.Config

-- Reason: the copies are plain tables that a test breaks on purpose, as a broken Config would.
type Loose = { [any]: any }

local FIELDS = table.freeze({ "TestId", "LiveId" })

-- Returns a copy of `config` that shares no table with it, so a test can change it.
local function copy(config: Loose): Loose
	local out = {}
	for key, value in config do
		out[key] = if type(value) == "table" then copy(value) else value
	end
	return out
end

-- The problems of the game's own shop once `change` broke a copy of it.
local function shopProblems(change: (shop: Loose) -> ()): { string }
	-- Reason: the frozen config is read as plain tables to copy it, and the broken copy stands in
	-- for the config type on purpose.
	local broken = copy(Shop :: any)
	change(broken)
	return ValidateShop.shop(broken :: any)
end

-- The one problem of `problems`; fails the test when there is not exactly one.
local function only(problems: { string }): string
	assert(#problems == 1, `expected one problem, got: {table.concat(problems, "; ")}`)
	return problems[1]
end

describe("ValidateShop.all", function()
	it("accepts the game's own config", function()
		expect(ValidateShop.all()).toEqual({})
		expect(ValidateProgress.all()).toEqual({})
	end)
end)

describe("ValidateProgress.all with a broken shop", function()
	afterEach(function()
		jest.unmock(Config.Shop)
		jest.resetModules()
	end)

	it("reports what ValidateShop finds, as the server does at its start", function()
		-- Reason: the broken copy stands in for the frozen config on purpose.
		local broken = copy(Shop :: any)
		broken.Products.SpeedX4.LiveId = -1
		jest.resetModules()
		jest.mock(Config.Shop, function()
			return broken
		end)
		local fresh = require(Config.ValidateProgress) :: typeof(ValidateProgress)

		expect(only(fresh.all())).toMatch("SpeedX4")
	end)
end)

describe("ValidateShop.shop with a broken id", function()
	it("names two products that share an id in the same game", function()
		for _, field in FIELDS do
			local problem = only(shopProblems(function(shop)
				shop.Products.SpeedX2[field] = 77
				shop.Products.CalmRefill[field] = 77
			end))
			expect(problem).toMatch("SpeedX2")
			expect(problem).toMatch("CalmRefill")
			expect(problem).toMatch(`{field} 77`)
		end
	end)

	it("lets a pass have the id of a product", function()
		for _, field in FIELDS do
			expect(shopProblems(function(shop)
				shop.Products.SpeedX2[field] = 77
				shop.Passes.DoubleCoins[field] = 77
			end)).toEqual({})
		end
	end)

	it("names an id that is used in both games", function()
		local problem = only(shopProblems(function(shop)
			shop.Products.SpeedX2.TestId = 77
			shop.Products.SpeedX2.LiveId = 77
		end))
		expect(problem).toMatch("SpeedX2")
		expect(problem).toMatch("77")
	end)

	it("names a negative id", function()
		for _, field in FIELDS do
			for _, id in { -1, 1.5, 0 / 0, math.huge } do
				local problem = only(shopProblems(function(shop)
					shop.Products.SpeedX4[field] = id
				end))
				expect(problem).toMatch("SpeedX4")
				expect(problem).toMatch(field)
			end
		end
	end)
end)

describe("ValidateShop.shop with a broken row", function()
	it("names a product without a row", function()
		local problem = only(shopProblems(function(shop)
			shop.Products.SecondChance = nil
		end))
		expect(problem).toMatch("SecondChance")
	end)

	it("names a row that no key sells", function()
		local problems = shopProblems(function(shop)
			shop.Products.SpeedX512 = copy(shop.Products.SpeedX16)
			shop.Passes.Gold = copy(shop.Passes.AutoCollect)
		end)
		expect(#problems).toBe(2)
		local text = table.concat(problems, "\n")
		expect(text).toMatch("SpeedX512")
		expect(text).toMatch("Gold")
	end)

	it("names a row without a text or a planned price", function()
		expect(only(shopProblems(function(shop)
			shop.Passes.AutoCollect.EffectText = ""
		end))).toMatch("EffectText")
		expect(only(shopProblems(function(shop)
			shop.Products.CoinsSmall.PlannedRobux = 0
		end))).toMatch("PlannedRobux")
	end)
end)

describe("ValidateShop.shop with broken numbers", function()
	it("names a coin pack that gives less than the one before", function()
		for _, field in { "Seconds", "Floor", "Share" } do
			local problem = only(shopProblems(function(shop)
				shop.Packs.CoinsMedium[field] = shop.Packs.CoinsSmall[field]
			end))
			expect(problem).toMatch("CoinsMedium")
			expect(problem).toMatch(field)
		end
	end)

	it("names a pack whose share is over 1", function()
		local problem = only(shopProblems(function(shop)
			shop.Packs.CoinsLarge.Share = 1.01
		end))
		expect(problem).toMatch("CoinsLarge")
		expect(problem).toMatch("Share")
	end)

	it("names a pass that stops being pending before its second read", function()
		expect(only(shopProblems(function(shop)
			shop.PassPendingSeconds = shop.PassConfirmSeconds
		end))).toMatch("PassPendingSeconds")
	end)

	it("names a number that is missing", function()
		expect(only(shopProblems(function(shop)
			shop.JoinWaitSeconds = nil
		end))).toMatch("JoinWaitSeconds")
	end)
end)

describe("ValidateShop.escape", function()
	it("names a window that ends after its own maximum", function()
		local trip = copy(Trip :: any)
		trip.EscapeWindowSeconds = trip.EscapeWindowMaxSeconds

		expect(only(ValidateShop.escape(trip :: any))).toMatch("EscapeWindowSeconds")
	end)

	it("names a present of Second Chances that is not a whole number", function()
		local trip = copy(Trip :: any)
		for _, count in { -1, 0.5 } do
			trip.FreeSecondChances = count
			expect(only(ValidateShop.escape(trip :: any))).toMatch("FreeSecondChances")
		end
		trip.FreeSecondChances = 0
		expect(ValidateShop.escape(trip :: any)).toEqual({})
	end)

	it("names a Second Chance that leaves the beast restless", function()
		local trip = copy(Trip :: any)
		trip.SecondChanceSleep = trip.RestlessAt

		expect(only(ValidateShop.escape(trip :: any))).toMatch("SecondChanceSleep")
	end)
end)

describe("ValidateShop.tutorial", function()
	it("names a species the game does not have", function()
		local tutorial = copy(Tutorial :: any)
		tutorial.RareSpecies = "meadow_dragon"

		local problem = only(ValidateShop.tutorial(tutorial :: any))
		expect(problem).toMatch("RareSpecies")
		expect(problem).toMatch("meadow_dragon")
	end)

	it("names a laid beast that would not sleep inside its biome", function()
		for _, field in { "FirstAlong", "SecondAlong", "RareAlong", "GoldenAlong" } do
			for _, along in { 0, 1, -0.1, 0 / 0 } do
				local tutorial = copy(Tutorial :: any)
				tutorial[field] = along
				expect(only(ValidateShop.tutorial(tutorial :: any))).toMatch(field)
			end
		end
	end)
end)
