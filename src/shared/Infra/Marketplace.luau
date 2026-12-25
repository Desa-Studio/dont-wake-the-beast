--!strict
-- Marketplace: the only module that talks to Roblox's marketplace and the only one that knows the
-- ids of what the game sells: everyone else names a product or a pass by its key (decision D85).
-- The receipts reach it through the ReceiptDesk that Main opened before anything else.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ReceiptDesk = require(ReplicatedStorage.Shared.Infra.ReceiptDesk)
local ShopIds = require(ReplicatedStorage.Shared.Rules.ShopIds)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

type Handler = (receipt: Shop.Receipt) -> boolean

local SCOPE = "Marketplace"

local Marketplace = {}

-- The id of `row` in the game of this server.
local function idOf(row: Config.Product): number
	return ShopIds.of(row, game.GameId)
end

-- The key of each row of `rows` that exists in Roblox, by its id.
local function keysById(rows: { [string]: Config.Product }): { [number]: string }
	local keys = {}
	for key, row in rows do
		local id = idOf(row)
		if id > 0 then
			keys[id] = key
		end
	end
	return keys
end

local PRODUCT_KEYS = keysById(Config.Products)
local PASS_KEYS = keysById(Config.Passes)

-- The row of `key` if it exists in Roblox.
local function rowOf(rows: { [string]: Config.Product }, key: string): Config.Product?
	local row = rows[key]
	return if row and idOf(row) > 0 then row else nil
end

-- Takes the receipts of `desk`: each one goes, by key, to what `handlerOf` returns.
local function takeReceipts(desk: ReceiptDesk.Desk, handlerOf: () -> Handler?)
	desk.take(function(info: { [string]: any }): boolean
		local handler = handlerOf()
		local isDone, answer = false, "nobody handles the receipts" :: unknown
		if handler then
			-- Reason: ValidateShop checks that every row of Products is a ProductKey.
			local key = PRODUCT_KEYS[info.ProductId] :: Shop.ProductKey?
			local receipt: Shop.Receipt =
				{ purchaseId = info.PurchaseId, userId = info.PlayerId, key = key }
			isDone, answer = pcall(handler, receipt)
		end
		if not isDone then
			Log.count(SCOPE, "receipt_failed")
			Log.warn(SCOPE, `the receipt {info.PurchaseId} was not handled: {tostring(answer)}`)
		end
		return isDone and answer == true
	end)
end

-- The marketplace over `service`: the one of the engine, or its double in a test. `desk` is the one that
-- hears the receipts of `service`. It hears no close of a product: each player tells of their own, with
-- the action PromptClosed.
-- Reason: in a test the service is a table, and GetPassOwnershipAsync is newer than the types of the
-- analyzer.
function Marketplace.over(service: any, desk: ReceiptDesk.Desk): Shop.Marketplace
	local promptClosed: Packages.Signal<Player, string, boolean> = Signal.new()
	local handler: Handler? = nil
	takeReceipts(desk, function(): Handler?
		return handler
	end)
	-- The connection lives as long as the server.
	service.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, isPurchased: boolean)
			local key = PASS_KEYS[passId]
			if key then
				promptClosed:Fire(player, key, isPurchased)
			end
		end
	)
	return table.freeze({
		isForSale = function(key: string): boolean
			return (rowOf(Config.Products, key) or rowOf(Config.Passes, key)) ~= nil
		end,
		prompt = function(player: Player, key: string)
			local product, pass = rowOf(Config.Products, key), rowOf(Config.Passes, key)
			if product then
				service:PromptProductPurchase(player, idOf(product))
			elseif pass then
				service:PromptGamePassPurchase(player, idOf(pass))
			end
		end,
		ownsPass = function(player: Player, key: Shop.PassKey): boolean
			local pass = rowOf(Config.Passes, key)
			-- Active: the player bought it or is on a free trial; nothing of a pass is saved (D87).
			return pass ~= nil and service:GetPassOwnershipAsync(player, idOf(pass)).Active == true
		end,
		onReceipt = function(newHandler: Handler)
			handler = newHandler
		end,
		PromptClosed = promptClosed,
	})
end

-- Returns the marketplace of this server, for `deps.marketplace`. Called once, by Main.
function Marketplace.live(desk: ReceiptDesk.Desk): Shop.Marketplace
	return Marketplace.over(MarketplaceService, desk)
end

return Marketplace
