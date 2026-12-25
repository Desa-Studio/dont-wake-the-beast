--!strict
-- Peddler: the states of the window of the night peddler that Layouts checks (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness

-- A seed of a player with `coins` by his side while he sells `offers`.
local function by(coins: number, offers: { any }?): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = Steps.home
		PeddlerScene.open(harness, coins)
		if offers then
			PeddlerScene.stock(harness, offers)
		end
	end
end

local PEDDLER: { Steps.State } = {
	{
		name = "Peddler.Rich",
		seed = by(1e6),
		panel = "Peddler",
		on = { "Small", "Notch", "Tablet", "Narrow", "Desktop" },
		apart = { "Header/TitleBox", "Header/Time" },
		shows = { "Shelf1Card", "Shelf2Card", "Shelf3Card", '"Energy Drink"', '"22K"' },
		hides = { "Toast" },
	},
	{
		name = "Peddler.LongestTexts",
		seed = by(0, {
			{ goods = "Speed", price = 999900000, amount = 1.38e6, isSold = true },
			{
				goods = "Beast",
				price = 999900000,
				species = "frost_rare",
				mutation = "Golden",
				size = "Large",
				isSold = false,
			},
			{ goods = "Chance", price = 999900000, isSold = false },
		}),
		panel = "Peddler",
		shows = { '"Snowdrift Snorer"', '"Second Chance"', '"Got it!"', '"Need 999.9M"' },
	},
}
table.freeze(PEDDLER)

return PEDDLER
