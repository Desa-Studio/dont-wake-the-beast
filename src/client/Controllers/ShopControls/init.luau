--!strict
-- ShopControls: what the shop panel and the Second Chance button read and ask for: what the player
-- bought, what is for sale and at what price, and the escape window (decisions D85 and D89). It
-- checks the shape of the state the server sends (Shapes), asks Roblox for the prices (Prices) and
-- turns a press into a request (Infra/Requests), which only asks for the prompt of Roblox: what the
-- player pays for comes in the state and in a notice, also when the answer was late or got lost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Requests = require(ReplicatedStorage.Shared.Infra.Requests)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Prices = require(script.Prices)
local Shapes = require(script.Shapes)

type ClientContext = ClientContext.ClientContext
type Signal<T...> = Packages.Signal<T...>

local SCOPE = "ShopControls"
local PANEL: ClientContext.PanelName = "Shop"
local SECOND_CHANCE: Shop.ProductKey = "SecondChance"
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
-- Fires with the key whose price arrived, or is late.
ShopControls.PriceChanged = priceChanged
-- Fires with the key whose request was sent, was answered or waited too long.
ShopControls.AskingChanged = askingChanged
-- Fires with the code of the server's refusal of a request.
ShopControls.Refused = refused

local ctx: ClientContext
-- Every connection of the module goes into a trove when it is made.
local connections = Trove.new()
local shop: Shop.ShopView? = nil
local window: Shop.EscapeView? = nil
-- What the player asked for, by key, what tells that one starts or stops to wait, and which ones the
-- others were told that wait.
local requests: Requests.Requests
local waitingChanged: Signal<> = Signal.new()
local waiting: { [string]: boolean } = {}

-- Asks for the price of all the panel sells, but for that of the Second Chance, which has no row.
local function askPanelPrices(retry: boolean)
	for _, key in ShopControls.view().forSale do
		if key ~= SECOND_CHANCE then
			Prices.ask(key, retry)
		end
	end
end

local function onShop(value: unknown)
	local read = if value == nil then nil else Shapes.shopOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored a shop state that has not the shape of a ShopView")
		return
	end
	shop = read
	if ShopControls.isForSale(SECOND_CHANCE) then
		Prices.ask(SECOND_CHANCE, false)
	end
	if ctx.PanelControls.current() == PANEL then
		askPanelPrices(false)
	end
	changed:Fire()
end

local function onEscape(value: unknown)
	local read = if value == nil then nil else Shapes.escapeOf(value)
	if value ~= nil and read == nil then
		Log.warn(SCOPE, "ignored an escape state that is not two instants and whether it was asked")
		return
	end
	if read and window == nil then
		Prices.ask(SECOND_CHANCE, true)
	end
	window = read
	escapeChanged:Fire(read)
end

-- What each key of the state is read with.
local READERS: { [string]: (value: unknown) -> () } = { shop = onShop, escape = onEscape }
table.freeze(READERS)

-- Tells of each key whose request started or stopped to wait.
local function onWaiting()
	for key, wasWaiting in table.clone(waiting) do
		local isWaiting = requests:isWaiting(key)
		if isWaiting ~= wasWaiting then
			waiting[key] = isWaiting
			askingChanged:Fire(key)
		end
	end
end

-- Sends `action` for `key`, unless the same one still waits for its answer. Each one is a new request:
-- the player who presses again wants the prompt, not to know that it opened before.
local function ask(key: string, action: string, args: { [string]: unknown }?)
	waiting[key] = waiting[key] == true
	requests:ask(key, { action = action, args = args })
end

-- Roblox says here that the prompt of a product closed: the server hears it from its own player. If it
-- never does, what waits for the prompt ends by its time.
local function onProductClosed(userId: number, productId: number, isPurchased: boolean)
	local key = Prices.productOf(productId)
	if key and userId == ctx.deps.userId then
		task.spawn(ctx.NetClient.request, "PromptClosed", { key = key, isPurchased = isPurchased })
	end
end

-- Stores dependencies and creates state. Must not yield.
function ShopControls.init(context: ClientContext)
	ctx = context
	requests = Requests.new(context, waitingChanged, refused)
	Prices.init(context, function(key: string)
		priceChanged:Fire(key)
	end)
end

-- Follows the shop and the escape window, starting from what already arrived, and the panel, whose
-- opening asks for the prices.
function ShopControls.start()
	local state = ctx.ClientState
	connections:Connect(waitingChanged, onWaiting)
	if ctx.deps.productClosed then
		connections:Connect(ctx.deps.productClosed, onProductClosed)
	end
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
	return Prices.of(key)
end

-- Whether Roblox did not give the price of `key` in time.
function ShopControls.isPriceLate(key: string): boolean
	return Prices.isLate(key)
end

-- Whether `key` is for sale with an empty id, which only a trial server does (decision D93).
function ShopControls.isTest(key: string): boolean
	return Prices.idOf(key) == 0 and ShopControls.isForSale(key)
end

-- Whether a request for `key` waits for its answer.
function ShopControls.isAsking(key: string): boolean
	return requests:isWaiting(key)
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

-- Tells the server that the player wants no Second Chance. Nobody waits for the answer: refused or lost, the window
-- ends by itself.
function ShopControls.declineSecondChance()
	task.spawn(ctx.NetClient.request, "SecondChanceDecline", {})
end

-- Checked here so that a drift from the interface the peers see fails in this file.
local controller: ClientContext.ShopControlsController = ShopControls

return controller
