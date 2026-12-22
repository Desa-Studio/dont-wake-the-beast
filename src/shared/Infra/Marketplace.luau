--!strict
-- Marketplace: the only module that talks to Roblox's marketplace and the only one that knows the
-- ids of what the game sells: everyone else names a product or a pass by its key (decision D85).
-- A skeleton until R001-T076: it sells nothing, owns nothing and hears no receipt.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)

local Marketplace = {}

-- Returns the marketplace of this server, for `deps.marketplace`.
function Marketplace.live(): Shop.Marketplace
	local promptClosed: Packages.Signal<Player, string, boolean> = Signal.new()
	return table.freeze({
		isForSale = function(_key: string): boolean
			return false
		end,
		prompt = function(_player: Player, _key: string) end,
		ownsPass = function(_player: Player, _key: Shop.PassKey): boolean
			return false
		end,
		onReceipt = function(_handler: (receipt: Shop.Receipt) -> boolean) end,
		PromptClosed = promptClosed,
	})
end

return Marketplace
