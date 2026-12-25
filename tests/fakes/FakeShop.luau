--!strict
-- FakeShop: the game's own Config/Shop with other ids, whatever ids the real one has, for the factory of a
-- `jest.mock`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local jest = JestGlobals.jest

local FakeShop = {}

-- `rows` of Config/Shop with the ids of `ids`, and 0 for the rest. They are those of the
-- test game, as `testGame` says.
local function withIds(rows: { [string]: any }, ids: { [string]: number }): { [string]: any }
	local copies = {}
	for key, row in rows do
		local copy = table.clone(row)
		copy.TestId = ids[key] or 0
		copy.LiveId = 0
		copies[key] = copy
	end
	return copies
end

-- Stands in for Rules/ShopIds, for the factory of a `jest.mock`: every place is the test game. The specs run
-- in it or, in Studio, in a file that was never published, where nothing has an id.
FakeShop.testGame = table.freeze({
	of = function(row: { read TestId: number }, gameId: number): number
		assert(gameId == game.GameId, "FakeShop: the id was asked for another universe")
		return row.TestId
	end,
})

-- Config/Shop as the game has it, but for the ids: a copy that a spec may change.
function FakeShop.configWith(ids: { [string]: number }): any
	-- Reason: Jest types what it requires as unknown; it is the module Config/Shop.
	local actual = jest.requireActual(ReplicatedStorage.Shared.Config.Shop) :: any
	local config = table.clone(actual :: { [string]: any })
	config.Products = withIds(config.Products, ids)
	config.Passes = withIds(config.Passes, ids)
	return config
end

return FakeShop
