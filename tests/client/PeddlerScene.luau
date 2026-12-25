--!strict
-- PeddlerScene: the night peddler as the client specs need him: here, with a stock, and the player by his side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local PeddlerRules = require(ReplicatedStorage.Shared.Rules.PeddlerRules)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)

type Harness = ClientHarness.Harness

local PeddlerScene = {}

-- Something cheap, a beast and a dream, as the server sends them.
PeddlerScene.offers = table.freeze({
	{ goods = "Drink", price = 1000, isSold = false },
	{ goods = "Beast", price = 1800, species = "meadow_uncommon", size = "Large", isSold = false },
	{
		goods = "Beast",
		price = 22000,
		species = "meadow_rare",
		mutation = "Golden",
		size = "Large",
		isSold = false,
	},
} :: { Peddler.Offer })

-- The next visit, or the one there is.
function PeddlerScene.moment(harness: Harness): Peddler.Moment
	return PeddlerRules.at(harness.clock:now())
end

-- Lets the clock get to `at`, and everybody know.
function PeddlerScene.goTo(harness: Harness, at: number)
	ClientHarness.advance(harness, at - harness.clock:now())
	-- What listens to a frame may hear of it before the controller of the peddler does.
	ClientHarness.advance(harness, 0)
end

-- Sends what he sells in the visit there is.
function PeddlerScene.stock(harness: Harness, offers: { Peddler.Offer }?)
	local visit = PeddlerScene.moment(harness).visit
	Steps.push(harness, { peddler = { visit = visit, offers = offers or PeddlerScene.offers } })
end

-- Has him here and selling to a player of plot 1 with `coins`.
function PeddlerScene.open(harness: Harness, coins: number)
	Steps.push(harness, { plot = 1, coins = coins, pen = {}, penCapacity = 10 })
	PeddlerScene.goTo(harness, PeddlerScene.moment(harness).opensAt + 1)
	PeddlerScene.stock(harness)
	ClientHarness.advance(harness, 0)
end

-- Puts the player in his circle.
function PeddlerScene.toHim(harness: Harness)
	local center = Config.At + Config.Circle
	harness.ownPosition = Vector3.new(center.X, 3, center.Y)
end

return PeddlerScene
