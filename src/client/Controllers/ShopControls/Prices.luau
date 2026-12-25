--!strict
-- Prices: what is known of the price of each key: its Robux for this player, that it is on its way,
-- or that it is late, because Roblox gave none or did not answer in PriceWaitSeconds. Each is asked
-- for in a thread of its own. A late one still counts when it comes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Log = require(ReplicatedStorage.Shared.Infra.Log)
local ShopIds = require(ReplicatedStorage.Shared.Rules.ShopIds)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local SCOPE = "ShopControls"

local Prices = {}

local ctx: ClientContext.ClientContext
local changed: (key: string) -> ()
local known: { [string]: number | "waiting" | "late" } = {}

-- Stores the context and what to call with the key whose price came or is late. Must not yield.
function Prices.init(context: ClientContext.ClientContext, onChanged: (key: string) -> ())
	ctx = context
	changed = onChanged
end

-- The id `key` has in this game and whether it is a pass; 0 for what does not exist there yet, and nil
-- for a key this client does not know.
function Prices.idOf(key: string): (number?, boolean)
	local pass = ShopConfig.Passes[key]
	if pass then
		return ShopIds.of(pass, game.GameId), true
	end
	local product = ShopConfig.Products[key]
	return if product then ShopIds.of(product, game.GameId) else nil, false
end

-- The key of the product with `id` in Roblox, or nil when it is not of this game.
function Prices.productOf(id: number): string?
	for key, row in ShopConfig.Products do
		if id > 0 and ShopIds.of(row, game.GameId) == id then
			return key
		end
	end
	return nil
end

-- Marks the price of `key` as late, unless it already came or was late before.
local function delayed(key: string, why: string)
	if known[key] == "waiting" then
		known[key] = "late"
		Log.warn(SCOPE, `no price for {key}: {why}`)
		changed(key)
	end
end

-- Asks Roblox for the price of `key`, unless it is known, on its way or has no id to ask for. A late
-- one is asked for again only with `retry`.
function Prices.ask(key: string, retry: boolean)
	local id, isPass = Prices.idOf(key)
	local price = known[key]
	local priceOf = ctx.deps.priceOf
	if priceOf == nil or id == nil or id == 0 or (price and not (retry and price == "late")) then
		return
	end
	known[key] = "waiting"
	task.delay(ShopConfig.PriceWaitSeconds, delayed, key, "Roblox takes too long")
	task.spawn(function()
		local got, answer = pcall(priceOf, id, isPass)
		if got and type(answer) == "number" and answer >= 0 and answer < math.huge then
			known[key] = answer
			changed(key)
			return
		end
		delayed(key, if got then "Roblox gave none" else tostring(answer))
	end)
end

-- The price of `key` in Robux, or nil while there is none.
function Prices.of(key: string): number?
	local price = known[key]
	return if type(price) == "number" then price else nil
end

-- Whether the price of `key` did not come in time.
function Prices.isLate(key: string): boolean
	return known[key] == "late"
end

return Prices
