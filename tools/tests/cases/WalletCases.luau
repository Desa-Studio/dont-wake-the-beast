--!strict
-- Tests for tools/lib/WalletGuard: the coins of a player change in one place of the server.
local Files = require("../../lib/Files")
local Harness = require("../Harness")
local WalletGuard = require("../../lib/WalletGuard")

local test, expectEqual = Harness.test, Harness.expectEqual

test("a service that writes coins is reported, however it writes them", function()
	for _, source in
		{
			"profile.coins = 0\n",
			"profile.coins += price\n",
			"session.profile.coins -= price\n",
			"profile.coins //= 2\n",
			'profile["coins"] = 0\n',
		}
	do
		local file = Files.fromSource("src/server/Services/Pen/init.luau", source)
		local found = WalletGuard.check({ file })
		expectEqual(#found, 1, source)
		expectEqual(found[1].rule, "wallet", "rule")
	end
end)

test("the wallet may write coins, and anybody may read them or name an own local so", function()
	local write = "profile.coins = balance\n"
	local read = "local coins = profile.coins\nif profile.coins == 0 then end\n"
		.. "local view = { coins = profile.coins }\n-- profile.coins = 0\n"
	local allowed = {
		Files.fromSource("src/server/Services/Wallet.luau", write),
		Files.fromSource("src/server/Services/Pen/init.luau", read),
		Files.fromSource("src/shared/Rules/RebirthRules.luau", write),
	}
	expectEqual(#WalletGuard.check(allowed), 0, "allowed")
end)

return {}
