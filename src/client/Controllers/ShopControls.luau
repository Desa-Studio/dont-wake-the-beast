--!strict
-- ShopControls: what the shop panel and the Second Chance button read and ask for: what the player
-- bought, what is for sale and at what price, and the escape window (decisions D85 and D89). A
-- skeleton until R001-T082: the shop never arrives and a request sends nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

type Signal<T...> = Packages.Signal<T...>

local NONE: { string } = {}
table.freeze(NONE)
-- What the player has until the server says otherwise.
local EMPTY: Shop.ShopView = table.freeze({
	step = 0,
	passes = NONE,
	forSale = NONE,
	secondChances = 0,
})

local changed: Signal<> = Signal.new()
local escapeChanged: Signal<Shop.EscapeView?> = Signal.new()
local priceChanged: Signal<string> = Signal.new()
local refused: Signal<string> = Signal.new()

local ShopControls = {}

ShopControls.name = "ShopControls"

-- Fires when the shop of the player changed.
ShopControls.Changed = changed
-- Fires with the escape window, or nil once it closed.
ShopControls.EscapeChanged = escapeChanged
-- Fires with the key whose price arrived.
ShopControls.PriceChanged = priceChanged
-- Fires with the code of the server's refusal of a request.
ShopControls.Refused = refused

-- Stores dependencies and creates state. Must not yield.
function ShopControls.init(_context: ClientContext.ClientContext) end

function ShopControls.start() end

-- What the player bought and what is for sale, as the server last sent it.
function ShopControls.view(): Shop.ShopView
	return EMPTY
end

-- Whether the server already sent the shop.
function ShopControls.isLoaded(): boolean
	return false
end

-- The escape window that is open, or nil while there is none.
function ShopControls.escape(): Shop.EscapeView?
	return nil
end

-- Whether the player can buy `key` now.
function ShopControls.isForSale(_key: string): boolean
	return false
end

-- The price of `key` in Robux for this player, or nil until Roblox answered.
function ShopControls.priceOf(_key: string): number?
	return nil
end

-- Whether `key` is for sale with an empty id, which only a trial server does (decision D93).
function ShopControls.isTest(_key: string): boolean
	return false
end

-- Asks the server for the prompt of the product or the pass `key`.
function ShopControls.buy(_key: string) end

-- Asks the server for the prompt of a Second Chance while the escape window is open.
function ShopControls.askSecondChance() end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ShopControlsController = ShopControls

return controller
