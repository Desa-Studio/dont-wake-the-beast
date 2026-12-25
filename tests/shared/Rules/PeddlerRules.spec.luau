--!strict
-- Tests for PeddlerRules: when the night peddler comes and goes, where he walks, what he brings and what he
-- asks for it (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local EVERY = NightConfig.EverySeconds
-- A night he comes with.
local VISIT = 3 * Config.EveryNights + Config.NightTurn
local FELL = VISIT * EVERY
local CLOSES = FELL + EVERY - NightConfig.WarnSeconds

-- A player with no more than Meadow open whose pen makes 10 coins per second.
local BUYER = { biome = "Meadow", penRate = 10, treadmill = 0, speedPerSecond = 5 }

describe("PeddlerRules.at", function()
	it("has him come with one of every three nights", function()
		local came = 0
		for index = VISIT, VISIT + 3 * Config.EveryNights - 1 do
			came += if PeddlerRules.comesWith(index) then 1 else 0
		end
		expect(PeddlerRules.comesWith(VISIT)).toBe(true)
		expect(came).toBe(3)
	end)

	it(
		"walks in as the night falls, sells, and walks out when the next one is announced",
		function()
			expect(PeddlerRules.at(FELL - 1).phase).toBe("Away")
			expect(PeddlerRules.at(FELL).phase).toBe("Coming")
			expect(PeddlerRules.at(FELL + Config.ComeSeconds).phase).toBe("Open")
			expect(PeddlerRules.at(CLOSES - 0.1).phase).toBe("Open")
			expect(PeddlerRules.at(CLOSES).phase).toBe("Leaving")
			expect(PeddlerRules.at(CLOSES + Config.LeaveSeconds).phase).toBe("Away")
		end
	)

	it("says which visit it is, when it opens and when it closes", function()
		local moment = PeddlerRules.at(FELL + 60)
		expect(moment.visit).toBe(VISIT)
		expect(moment.opensAt).toBe(FELL + Config.ComeSeconds)
		expect(moment.closesAt).toBe(CLOSES)
	end)

	it("says while he is away when he comes back", function()
		local moment = PeddlerRules.at(CLOSES + Config.LeaveSeconds)
		expect(moment.visit).toBe(VISIT + Config.EveryNights)
		expect(moment.opensAt).toBe(FELL + Config.EveryNights * EVERY + Config.ComeSeconds)
	end)

	it("is away the whole visit when he does not come", function()
		local moment = PeddlerRules.at(FELL + 60)
		expect(PeddlerRules.notComing(moment)).toEqual({
			phase = "Away",
			visit = moment.visit,
			share = 0,
			opensAt = moment.opensAt,
			closesAt = moment.closesAt,
		})
	end)

	it("is gone before the night that follows falls", function()
		expect(Config.LeaveSeconds).toBeLessThan(NightConfig.WarnSeconds)
	end)
end)

describe("PeddlerRules.place", function()
	it("goes from the woods to his place and back, and stays there while he sells", function()
		local function along(now: number): number
			return (PeddlerRules.place(PeddlerRules.at(now)))
		end
		expect(along(FELL)).toBe(0)
		expect(along(FELL + Config.ComeSeconds / 2)).toBeCloseTo(0.5)
		expect(along(FELL + Config.ComeSeconds)).toBe(1)
		expect(along(CLOSES - 1)).toBe(1)
		expect(along(CLOSES)).toBe(1)
		expect(along(CLOSES + Config.LeaveSeconds - 0.01)).toBeLessThan(0.02)
	end)

	it("turns around before he walks back", function()
		local function facing(now: number): number
			local _, turn = PeddlerRules.place(PeddlerRules.at(now))
			return turn
		end
		expect(facing(FELL)).toBe(0)
		expect(facing(CLOSES)).toBe(0)
		expect(facing(CLOSES + Config.LeaveSeconds / 2)).toBe(180)
	end)
end)

describe("PeddlerRules.offers", function()
	it("puts one thing on each shelf, each with a price in whole coins", function()
		for turn = 0, 29 do
			local offers = PeddlerRules.offers(VISIT + turn * Config.EveryNights, BUYER)
			expect(#offers).toBe(#Config.Shelves)
			for _, offer in offers do
				expect(offer.price % 1).toBe(0)
				expect(offer.price).toBeGreaterThan(0)
				expect(offer.isSold).toBe(false)
			end
		end
	end)

	it("changes every shelf from one visit to the next", function()
		for turn = 0, 29 do
			local visit = VISIT + turn * Config.EveryNights
			local now = PeddlerRules.offers(visit, BUYER)
			local after = PeddlerRules.offers(visit + Config.EveryNights, BUYER)
			for shelf, offer in now do
				expect(after[shelf]).never.toEqual(offer)
			end
		end
	end)

	it("brings the same to everybody in the same visit", function()
		expect(PeddlerRules.offers(VISIT, BUYER)).toEqual(PeddlerRules.offers(VISIT, BUYER))
	end)
end)

describe("PeddlerRules.offers and the player", function()
	it("brings beasts of the biome of the player", function()
		local buyer = table.clone(BUYER)
		buyer.biome = "Swamp"
		for turn = 0, 29 do
			for _, offer in PeddlerRules.offers(VISIT + turn * Config.EveryNights, buyer) do
				if offer.goods == "Beast" then
					expect(string.match(offer.species or "", "^swamp_")).toBe("swamp_")
				else
					expect(offer.species).toBeNil()
				end
			end
		end
	end)

	it(
		"sells what the player bought in this visit no more, and all of it in another one",
		function()
			local bought = { visit = VISIT, shelves = { 2 } }
			local now = PeddlerRules.offers(VISIT, BUYER, bought)
			expect({ now[1].isSold, now[2].isSold, now[3].isSold }).toEqual({ false, true, false })
			local after = PeddlerRules.offers(VISIT + Config.EveryNights, BUYER, bought)
			expect(after[2].isSold).toBe(false)
		end
	)
end)

describe("The shelves of the night peddler", function()
	it("have no Crystal and no Shadow: finding one of those is for the trips", function()
		local seen = 0
		for _, shelf in Config.Shelves do
			for _, ware in shelf do
				seen += 1
				expect(ware.Mutation == nil or ware.Mutation == "Golden").toBe(true)
			end
		end
		expect(seen).toBe(10)
	end)

	it("bring the same three things together again only after thirty visits", function()
		local first = PeddlerRules.waresOf(VISIT)
		local again: { number } = {}
		for turn = 1, 30 do
			local wares = PeddlerRules.waresOf(VISIT + turn * Config.EveryNights)
			if wares[1] == first[1] and wares[2] == first[2] and wares[3] == first[3] then
				table.insert(again, turn)
			end
		end
		expect(again).toEqual({ 30 })
	end)
end)

describe("PeddlerRules.offerOf", function()
	it("asks for a beast the seconds of what it makes", function()
		local ware = { Goods = "Beast", Rarity = "Rare", Mutation = "Golden", BeastSeconds = 900 }
		-- 8 coins per second, twice over: 14,400, rounded up.
		expect(PeddlerRules.offerOf(ware :: any, BUYER)).toEqual({
			goods = "Beast",
			species = "meadow_rare",
			mutation = "Golden",
			price = 15000,
			isSold = false,
		})
	end)

	it("asks for what the pen makes, and never below the floor", function()
		local ware = { Goods = "Chance", PenSeconds = 600, Floor = 5000 }
		expect(PeddlerRules.offerOf(ware :: any, BUYER).price).toBe(6000)
		local poor = table.clone(BUYER)
		poor.penRate = 1
		expect(PeddlerRules.offerOf(ware :: any, poor).price).toBe(5000)
	end)

	it("sells an Energy Drink for a share of its price at that treadmill", function()
		local buyer = table.clone(BUYER)
		buyer.treadmill = 2
		local ware = { Goods = "Drink", DrinkShare = 0.5 }
		expect(PeddlerRules.offerOf(ware :: any, buyer).price).toBe(
			TreadmillRules.drinkPrice(2) / 2
		)
	end)

	it("gives the Speed that TrainSeconds of the treadmill of the player would", function()
		local buyer = table.clone(BUYER)
		buyer.speedPerSecond = 17.6
		local ware = { Goods = "Speed", PenSeconds = 90, Floor = 300 }
		expect(PeddlerRules.offerOf(ware :: any, buyer).amount).toBe(17.6 * Config.TrainSeconds)
	end)
end)

describe("PeddlerRules.tidy", function()
	it("rounds a price up to two figures, so that it is read at a glance", function()
		expect(PeddlerRules.tidy(28800)).toBe(29000)
		expect(PeddlerRules.tidy(812.5)).toBe(820)
		expect(PeddlerRules.tidy(45.2)).toBe(46)
		expect(PeddlerRules.tidy(1000)).toBe(1000)
		expect(PeddlerRules.tidy(0.4)).toBe(1)
	end)
end)

describe("PeddlerRules.inCircle", function()
	local center = Config.At + Config.Circle

	it("holds who stands in the circle, and a little farther who already was", function()
		local edge = center + Vector2.new(Config.CircleSize / 2 + 0.5, 0)
		expect(PeddlerRules.inCircle({ x = center.X, z = center.Y }, false)).toBe(true)
		expect(PeddlerRules.inCircle({ x = edge.X, z = edge.Y }, false)).toBe(false)
		expect(PeddlerRules.inCircle({ x = edge.X, z = edge.Y }, true)).toBe(true)
	end)

	it(
		"sells from farther than the circle holds, so that a slow connection does not refuse",
		function()
			expect(Config.ReachStuds).toBeGreaterThan(Config.CircleSize / 2 + 1)
			expect(PeddlerRules.canReach({ x = center.X + Config.ReachStuds - 0.1, z = center.Y })).toBe(
				true
			)
			expect(PeddlerRules.canReach({ x = center.X + Config.ReachStuds + 0.1, z = center.Y })).toBe(
				false
			)
		end
	)
end)
