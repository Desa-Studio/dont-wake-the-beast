--!strict
-- Shop: the states of the shop panel that Layouts checks (R001-T122). Every id of Config/Shop is 0, so
-- what is for sale is a pretend purchase; the states with a price say otherwise to the panel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(script.Parent.Steps)

type Harness = ClientHarness.Harness
type Values = { [string]: unknown }

-- The products, but for the Second Chance, and the passes.
local ALL: { string } = {}
for _, key in Shop.ProductKeys do
	if key ~= "SecondChance" then
		table.insert(ALL, key)
	end
end
for _, key in Shop.PassKeys do
	table.insert(ALL, key)
end
table.freeze(ALL)

-- A seed that sends a shop with nothing bought nor for sale but what `view` says, and `values` of the
-- rest of the state.
local function sells(view: Values, values: Values?): (harness: Harness) -> ()
	return function(harness: Harness)
		harness.ownPosition = Steps.home
		local shop: Values = { step = 0, passes = {}, forSale = {}, secondChances = 0 }
		for key, value in view do
			shop[key] = value
		end
		local all = table.clone(values or {})
		all.shop = shop
		Steps.push(harness, all)
	end
end

-- The same with real prices of `price` Robux, or late ones with nil.
local function priced(view: Values, price: number?, values: Values?): (harness: Harness) -> ()
	return function(harness: Harness)
		-- Reason: the screens read these functions by name each time; the module is loaded anew for
		-- each state.
		local controls =
			require(StarterPlayer.StarterPlayerScripts.Client.Controllers.ShopControls) :: any
		controls.isTest = function(): boolean
			return false
		end
		controls.priceOf = function(): number?
			return price
		end
		controls.isPriceLate = function(): boolean
			return price == nil
		end
		sells(view, values)(harness)
	end
end

-- What a player near the end has: the largest pack pays the longest amount there is.
local RICH: Values = Steps.trip(0, {
	rebirths = 10,
	uncollected = { value = 0, at = 1000, rate = 2500000 },
})

local SHOP: { Steps.State } = {
	{
		name = "Shop.Loading",
		seed = function() end,
		panel = "Shop",
		shows = { "Waiting" },
		hides = { "BuyButton", "SpeedX2Row" },
	},
	{
		name = "Shop.Soon",
		seed = sells({}),
		panel = "Shop",
		shows = { "SpeedX2Row", "BuyButton" },
		hides = { "Waiting", "TestButton", "LockBadge" },
	},
	{
		name = "Shop.Open",
		seed = sells({ step = 1, passes = { "Vip" }, forSale = ALL }, Steps.trip(0)),
		panel = "Shop",
		shows = { "Current", "CheckBadge", "TestButton", "LockBadge" },
	},
	{
		name = "Shop.Prices",
		seed = priced({ step = 1, forSale = ALL }, 1299, Steps.trip(0)),
		panel = "Shop",
		shows = { "BuyButton", "LockBadge", "CheckBadge" },
		hides = { "TestButton" },
	},
	{
		name = "Shop.NoPrice",
		seed = priced({ forSale = ALL }, nil),
		panel = "Shop",
		shows = { "BuyButton", "Note" },
		hides = { "TestButton" },
	},
	{
		name = "Shop.Confirming",
		seed = priced({
			step = 4,
			forSale = ALL,
			pending = { "DoubleCoins" },
			unread = { "AutoCollect" },
		}, 299),
		panel = "Shop",
		shows = { "Note", "CheckBadge" },
	},
	{
		name = "Shop.Rich",
		seed = priced({
			step = 4,
			passes = Shop.PassKeys,
			forSale = ALL,
			secondChances = 12,
		}, 12999, RICH),
		panel = "Shop",
		shows = { "CoinsLargeRow", "CheckBadge" },
	},
	{
		name = "Shop.Opening",
		seed = function(harness: Harness)
			priced({ forSale = ALL }, 99, Steps.trip(0))(harness)
			-- The server never answers.
			harness.answers.BuyProduct = function(): unknown
				return coroutine.yield()
			end
			local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
			require(Controllers.ShopControls).buy("SpeedX2")
		end,
		panel = "Shop",
		shows = { "BuyButton", "SpeedX2Row", Steps.text(Copy.Panels.Shop.Opening) },
		hides = { "Toast" },
	},
	{
		name = "Shop.Refused",
		seed = function(harness: Harness)
			priced({ forSale = ALL }, 99, Steps.trip(0))(harness)
			harness.answers.BuyProduct = function()
				return Result.fail("busy")
			end
			local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers
			require(Controllers.ShopControls).buy("SpeedX2")
		end,
		panel = "Shop",
		shows = { "BuyButton", "Toast" },
	},
}
table.freeze(SHOP)

return SHOP
