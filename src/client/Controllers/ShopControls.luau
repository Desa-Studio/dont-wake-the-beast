--!strict
-- ShopControls: what the shop panel and the Second Chance button read and ask for: what the player
-- bought, what is for sale and at what price, and the escape window (decisions D85 and D89). It
-- checks the shape of the state the server sends, asks Roblox for each price in a thread of its own
-- and turns a press into a request. A request is not sent again while the same one waits for its
-- answer, so a double tap sends one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "ShopControls"
local PANEL: ClientContext.PanelName = "Shop"
local SECOND_CHANCE: Shop.ProductKey = "SecondChance"
-- How many steps the Speed ladder has: its first multiplier is that of who bought none.
local TOP_STEP = #Treadmill.Ladder - 1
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
local askingChanged: Signal<string> = Signal.new()
local refused: Signal<string> = Signal.new()

local ShopControls = {}

ShopControls.name = "ShopControls"

-- Fires when the shop of the player changed.
ShopControls.Changed = changed
-- Fires with the escape window, or nil once it closed.
ShopControls.EscapeChanged = escapeChanged
-- Fires with the key whose price arrived.
ShopControls.PriceChanged = priceChanged
-- Fires with the key whose request was sent, or answered.
ShopControls.AskingChanged = askingChanged
-- Fires with the code of the server's refusal of a request.
ShopControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local shop: Shop.ShopView? = nil
local window: Shop.EscapeView? = nil
-- What is known of the price of each key asked for: its Robux, or that it waits or failed.
local prices: { [string]: number | "waiting" | "failed" } = {}
-- The keys whose request has not been answered yet.
local waiting: { [string]: boolean } = {}

-- Whether `value` is a finite number of 0 or more.
local function isAmount(value: unknown): boolean
	return type(value) == "number" and value == value and value >= 0 and value ~= math.huge
end

-- Whether `value` is a whole number of 0 or more.
local function isCount(value: unknown): boolean
	-- Reason: read as a number only once isAmount said it is one.
	return isAmount(value) and (value :: number) % 1 == 0
end

-- Whether `value` is a list of strings.
local function isKeys(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	-- Reason: the value crossed the wire; each item is checked here.
	for _, key in value :: { [unknown]: unknown } do
		if type(key) ~= "string" then
			return false
		end
	end
	return true
end

-- Reads a shop that crossed the wire, or returns nil when it is not one.
local function shopOf(value: unknown): Shop.ShopView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local step, chances = fields.step, fields.secondChances
	local counts = isCount(step) and (step :: number) <= TOP_STEP and isCount(chances)
	if not (counts and isKeys(fields.passes) and isKeys(fields.forSale)) then
		return nil
	end
	-- Reason: the four fields were checked above.
	return table.freeze({
		step = step :: any,
		passes = fields.passes :: any,
		forSale = fields.forSale :: any,
		secondChances = chances :: any,
	})
end

-- Reads an escape window that crossed the wire, or returns nil when it is not one.
local function escapeOf(value: unknown): Shop.EscapeView?
	if type(value) ~= "table" then
		return nil
	end
	-- Reason: the value crossed the wire; each field is checked before it is kept.
	local fields = value :: { [string]: unknown }
	local endsAt, openedAt, requested = fields.endsAt, fields.openedAt, fields.requested
	if not (isAmount(endsAt) and isAmount(openedAt) and type(requested) == "boolean") then
		return nil
	end
	-- Reason: both instants are finite numbers, checked above.
	return table.freeze({
		endsAt = endsAt :: any,
		openedAt = openedAt :: any,
		requested = requested,
	})
end

-- The id `key` has in Roblox and whether it is a pass; 0 for what does not exist there yet, and nil
-- for a key this client does not know.
local function idOf(key: string): (number?, boolean)
	local pass = ShopConfig.Passes[key]
	if pass then
		return pass.Id, true
	end
	local product = ShopConfig.Products[key]
	return if product then product.Id else nil, false
end

-- Asks Roblox for the price of `key` in a thread of its own, unless it is known, on its way or has
-- no id to ask for. One that failed is asked for again only with `retry`.
local function askPrice(key: string, retry: boolean)
	local id, isPass = idOf(key)
	local known = prices[key]
	local priceOf = ctx.deps.priceOf
	if priceOf == nil or id == nil or id == 0 or (known and not (retry and known == "failed")) then
		return
	end
	prices[key] = "waiting"
	task.spawn(function()
		local got, price = pcall(priceOf, id, isPass)
		if got and price and isAmount(price) then
			prices[key] = price
			priceChanged:Fire(key)
			return
		end
		prices[key] = "failed"
		Log.warn(SCOPE, `no price for {key}: {if got then "Roblox gave none" else tostring(price)}`)
	end)
end

-- Asks for the price of all the panel sells, but for that of the Second Chance, which has no row.
local function askPanelPrices(retry: boolean)
	for _, key in ShopControls.view().forSale do
		if key ~= SECOND_CHANCE then
			askPrice(key, retry)
		end
	end
end

local function onShop(value: unknown)
	local read = if value == nil then nil else shopOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored a shop state that is not step, passes, sale and Second Chances")
		return
	end
	shop = read
	if ShopControls.isForSale(SECOND_CHANCE) then
		askPrice(SECOND_CHANCE, false)
	end
	if ctx.PanelControls.current() == PANEL then
		askPanelPrices(false)
	end
	changed:Fire()
end

local function onEscape(value: unknown)
	local read = if value == nil then nil else escapeOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored an escape state that is not two instants and whether it was asked")
		return
	end
	if read and window == nil then
		askPrice(SECOND_CHANCE, true)
	end
	window = read
	escapeChanged:Fire(read)
end

-- What each key of the state is read with.
local READERS: { [string]: (value: unknown) -> () } = { shop = onShop, escape = onEscape }
table.freeze(READERS)

-- Sends `action` for `key` in a thread of its own, unless the same one still waits for its answer,
-- and fires Refused if the server refuses it.
local function ask(key: string, action: string, args: { [string]: unknown }?)
	if waiting[key] then
		return
	end
	waiting[key] = true
	askingChanged:Fire(key)
	task.spawn(function()
		local result = ctx.NetClient.request(action, args)
		waiting[key] = nil
		askingChanged:Fire(key)
		if not result.ok then
			refused:Fire(result.code)
		end
	end)
end

-- Stores dependencies and creates state. Must not yield.
function ShopControls.init(context: ClientContext)
	ctx = context
end

-- Follows the shop and the escape window, starting from what already arrived, and the panel, whose
-- opening asks for the prices.
function ShopControls.start()
	local state = ctx.ClientState
	for key, read in READERS do
		connections:Connect(state.changed(key), read)
		local arrived = state.get(key)
		if arrived ~= nil then
			read(arrived)
		end
	end
	connections:Connect(ctx.PanelControls.Changed, function(current: ClientContext.PanelName?)
		if current == PANEL then
			askPanelPrices(true)
		end
	end)
end

-- What the player bought and what is for sale, as the server last sent it.
function ShopControls.view(): Shop.ShopView
	return shop or EMPTY
end

-- Whether the server already sent the shop.
function ShopControls.isLoaded(): boolean
	return shop ~= nil
end

-- The escape window that is open, or nil while there is none.
function ShopControls.escape(): Shop.EscapeView?
	return window
end

-- Whether the player can buy `key` now.
function ShopControls.isForSale(key: string): boolean
	return table.find(ShopControls.view().forSale, key) ~= nil
end

-- The price of `key` in Robux for this player, or nil until Roblox answered.
function ShopControls.priceOf(key: string): number?
	local known = prices[key]
	return if type(known) == "number" then known else nil
end

-- Whether `key` is for sale with an empty id, which only a trial server does (decision D93).
function ShopControls.isTest(key: string): boolean
	return idOf(key) == 0 and ShopControls.isForSale(key)
end

-- Whether a request for `key` waits for its answer.
function ShopControls.isAsking(key: string): boolean
	return waiting[key] == true
end

-- Asks the server for the prompt of the product or the pass `key`.
function ShopControls.buy(key: string)
	-- Reason: any string may be asked about; only the keys of the passes are found.
	local isPass = table.find(Shop.PassKeys :: { string }, key) ~= nil
	ask(key, if isPass then "BuyPass" else "BuyProduct", { key = key })
end

-- Asks the server for the prompt of a Second Chance while the escape window is open.
function ShopControls.askSecondChance()
	ask(SECOND_CHANCE, "SecondChanceRequest")
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ShopControlsController = ShopControls

return controller
