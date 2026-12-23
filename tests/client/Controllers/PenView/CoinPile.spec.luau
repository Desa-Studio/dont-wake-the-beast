--!strict
-- Tests for CoinPile: how many coins there are has to be read over a heap of any size.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CoinPile = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.PenView.CoinPile)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A height no heap reaches.
local FAR = 1000

-- How far the bottom of the label of a heap of `value` coins is over the top of its highest coin.
local function clearance(value: number): number
	local pile = CoinPile.new("Pile", CFrame.new(), ReplicatedStorage)
	CoinPile.set(pile, value)
	CoinPile.step(pile, FAR, true)
	local top = 0
	for _, coin in pile.coins do
		-- The highest coin stands on its edge: its height is its diameter.
		top = math.max(top, coin.Position.Y + coin.Size.Y / 2)
	end
	local gui = assert(pile.model:FindFirstChildWhichIsA("BillboardGui", true), "expected a label")
	local bottom = gui.StudsOffset.Y - gui.Size.Y.Scale / 2
	CoinPile.release(pile)
	return bottom - top
end

-- The heights of the middles of the coins of a heap of `value` that lie flat, from the lowest.
local function heights(value: number): { number }
	local pile = CoinPile.new("Pile", CFrame.new(), ReplicatedStorage)
	CoinPile.set(pile, value)
	CoinPile.step(pile, FAR, true)
	local found = {}
	for _, coin in pile.coins do
		-- The axis of a coin is its RightVector: upright while it lies flat.
		if math.abs(coin.CFrame.RightVector.Y) > 0.99 then
			table.insert(found, coin.Position.Y)
		end
	end
	CoinPile.release(pile)
	table.sort(found)
	return found
end

-- How many coins of `pile` are not where or as big as `before` says.
local function touched(pile: CoinPile.Pile, before: { Vector3 }): number
	local count = 0
	for at, coin in pile.coins do
		count += if coin.Size == before[at] then 0 else 1
	end
	return count
end

describe("CoinPile as its coins accrue", function()
	it("puts its coins again only once the heap is a hundredth bigger", function()
		local pile = CoinPile.new("Pile", CFrame.new(), ReplicatedStorage)
		CoinPile.set(pile, 10000)
		CoinPile.step(pile, FAR, true)
		local before = {}
		for at, coin in pile.coins do
			before[at] = coin.Size
		end

		CoinPile.set(pile, 10050)
		expect(pile.label.Text).toBe("10,050")
		expect(touched(pile, before)).toBe(0)

		CoinPile.set(pile, 12000)
		expect(touched(pile, before)).toBe(#pile.coins)
		CoinPile.release(pile)
	end)
end)

describe("CoinPile", function()
	it("puts no two coins in the same plane", function()
		for _, value in { 200, 10000, 2000000 } do
			local found = heights(value)
			expect(#found).toBe(19)
			local closest = math.huge
			for at = 2, #found do
				closest = math.min(closest, found[at] - found[at - 1])
			end
			expect(closest).toBeGreaterThanOrEqual(0.02 - 1e-4)
		end
	end)

	it("keeps the amount over the top coin, however big the heap is", function()
		for _, value in { 0, 10, 5313, 29931, 1000000 } do
			expect({ value = value, over = clearance(value) > 0 }).toEqual({
				value = value,
				over = true,
			})
		end
	end)
end)
