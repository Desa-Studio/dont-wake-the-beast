--!strict
-- ShopSteps: what the specs of the shop share: the shop state as the server sends it, and the
-- game's own Config/Shop with other ids, since every id of the real one is 0 (decision D85).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local jest = JestGlobals.jest

local ShopSteps = {}

-- `rows` of Config/Shop with the ids of `ids`, and 0 for the rest.
local function withIds(rows: { [string]: any }, ids: { [string]: number }): { [string]: any }
	local copies = {}
	for key, row in rows do
		local copy = table.clone(row)
		copy.Id = ids[key] or 0
		copies[key] = copy
	end
	return copies
end

-- Config/Shop as the game has it, but for the ids: for the factory of a `jest.mock`.
function ShopSteps.configWith(ids: { [string]: number }): any
	-- Reason: Jest types what it requires as unknown; it is the module Config/Shop.
	local actual = jest.requireActual(ReplicatedStorage.Shared.Config.Shop) :: any
	local config = table.clone(actual :: { [string]: any })
	config.Products = withIds(config.Products, ids)
	config.Passes = withIds(config.Passes, ids)
	return config
end

-- Sends `values` of the player's state the way the server would, and clears `cleared`.
function ShopSteps.pushRaw(
	harness: ClientHarness.Harness,
	values: { [string]: unknown },
	cleared: { string }?
)
	local listener = assert(harness.stateListener, "ShopSteps: ClientState is not listening")
	listener({ values = values, cleared = cleared or {} })
end

-- Sends a shop state: nothing bought and nothing for sale but what `view` says.
function ShopSteps.push(harness: ClientHarness.Harness, view: { [string]: unknown })
	local shop: { [string]: unknown } = { step = 0, passes = {}, forSale = {}, secondChances = 0 }
	for key, value in view do
		shop[key] = value
	end
	ShopSteps.pushRaw(harness, { shop = shop })
end

-- Has the player carry `count` beasts, all awake: more than one, in the biggest cart.
function ShopSteps.carry(harness: ClientHarness.Harness, count: number)
	local cargo = {}
	for index = 1, count do
		cargo[index] = { id = `b{index}`, species = "meadow_rare", value = 0, at = 1000, rate = 0 }
	end
	local cage = { value = 0, at = 1000, rate = 0 }
	local cart = { index = 5, slots = 6, mode = "out", cage = cage, cageMax = 300 }
	ShopSteps.pushRaw(harness, { trip = cargo, cart = if count > 1 then cart else nil })
end

return ShopSteps
