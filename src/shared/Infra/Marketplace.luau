--!strict
-- Marketplace: the only module that talks to Roblox's marketplace and the only one that knows the
-- ids of what the game sells: everyone else names a product or a pass by its key (decision D85). It
-- is also the only one that assigns ProcessReceipt: with nobody there Roblox takes every purchase as
-- granted, so it does it at once, whatever is for sale, and says no until somebody handles them.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

type Handler = (receipt: Shop.Receipt) -> boolean

local SCOPE = "Marketplace"

local Marketplace = {}

-- The key of each row of `rows` that exists in Roblox, by its id.
local function keysById(rows: { [string]: Config.Product }): { [number]: string }
	local keys = {}
	for key, row in rows do
		if row.Id > 0 then
			keys[row.Id] = key
		end
	end
	return keys
end

local PRODUCT_KEYS = keysById(Config.Products)
local PASS_KEYS = keysById(Config.Passes)

-- The row of `key` if it exists in Roblox.
local function rowOf(rows: { [string]: Config.Product }, key: string): Config.Product?
	local row = rows[key]
	return if row and row.Id > 0 then row else nil
end

-- Assigns ProcessReceipt on `service`: each receipt goes, by key, to what `handlerOf` returns. Only
-- a handler that answers true closes it; with none, or one that throws, Roblox sends it again.
-- Reason: the callback of a service is written, and in a test the service is a table.
local function takeReceipts(service: any, handlerOf: () -> Handler?)
	service.ProcessReceipt = function(info: { [string]: any }): Enum.ProductPurchaseDecision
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
		return if isDone and answer == true
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

-- The marketplace over `service` and `players`: the ones of the engine, or their doubles in a test.
-- Reason: `service` as above, and GetPassOwnershipAsync is newer than the types of the analyzer.
function Marketplace.over(service: any, players: Players): Shop.Marketplace
	local promptClosed: Packages.Signal<Player, string, boolean> = Signal.new()
	local handler: Handler? = nil
	takeReceipts(service, function(): Handler?
		return handler
	end)
	-- Both connections live as long as the server.
	service.PromptProductPurchaseFinished:Connect(
		function(userId: number, productId: number, isPurchased: boolean)
			local player, key = players:GetPlayerByUserId(userId), PRODUCT_KEYS[productId]
			if player and key then
				promptClosed:Fire(player, key, isPurchased)
			end
		end
	)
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
				service:PromptProductPurchase(player, product.Id)
			elseif pass then
				service:PromptGamePassPurchase(player, pass.Id)
			end
		end,
		ownsPass = function(player: Player, key: Shop.PassKey): boolean
			local pass = rowOf(Config.Passes, key)
			-- Active: the player bought it or is on a free trial; nothing of a pass is saved (D87).
			return pass ~= nil and service:GetPassOwnershipAsync(player, pass.Id).Active == true
		end,
		onReceipt = function(newHandler: Handler)
			handler = newHandler
		end,
		PromptClosed = promptClosed,
	})
end

-- Returns the marketplace of this server, for `deps.marketplace`. Called once, by Main.
function Marketplace.live(): Shop.Marketplace
	return Marketplace.over(MarketplaceService, Players)
end

return Marketplace
