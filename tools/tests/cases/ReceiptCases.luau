--!strict
-- Tests for tools/lib/ReceiptGuard: Main answers for the receipts before anything that can throw.
local Files = require("../../lib/Files")
local Harness = require("../Harness")
local ReceiptGuard = require("../../lib/ReceiptGuard")

local test, expectEqual = Harness.test, Harness.expectEqual

local SERVICES = 'local MarketplaceService = game:GetService("MarketplaceService")\n'
	.. 'local Players = game:GetService("Players")\n'
local REQUIRE = "local ReceiptDesk = require(ReplicatedStorage.Shared.Infra.ReceiptDesk)\n"
local OPEN = "local receiptDesk = ReceiptDesk.open(MarketplaceService)\n"
local REST = "local Validate = require(Shared.Config.Validate)\nValidate.assert()\n"
local DESK = "--!strict\nlocal ReceiptDesk = {}\nreturn ReceiptDesk\n"

test("a Main that opens the receipt desk first is accepted", function()
	expectEqual(#ReceiptGuard.check("Main", SERVICES .. REQUIRE .. OPEN .. REST, DESK), 0, "found")
end)

test("a Main that opens the receipt desk later, twice or never is reported", function()
	for _, main in
		{
			SERVICES .. REST .. REQUIRE .. OPEN,
			SERVICES .. REQUIRE .. REST .. OPEN,
			SERVICES .. REQUIRE .. "Validate.assert()\n" .. OPEN,
			SERVICES .. REQUIRE .. 'error("stop")\n' .. OPEN,
			SERVICES .. REQUIRE .. 'error "stop"\n' .. OPEN,
			SERVICES .. REQUIRE .. "if isReady then " .. OPEN .. " end\n",
			SERVICES .. REQUIRE .. OPEN .. OPEN,
			SERVICES .. REQUIRE .. "-- " .. OPEN .. REST,
		}
	do
		local found = ReceiptGuard.check("Main", main, DESK)
		expectEqual(#found, 1, main)
		expectEqual(found[1].rule, "receipts", "rule")
	end
end)

test("a receipt desk that requires another module is reported", function()
	local main = SERVICES .. REQUIRE .. OPEN .. REST
	local desk = "local Log = require(script.Parent.Log)\n" .. DESK
	expectEqual(#ReceiptGuard.check("Main", main, desk), 1, "found")
end)

test(
	"a receipt callback outside the desk is reported, and in the desk or in tests is not",
	function()
		local assign = "Service.ProcessReceipt = nil -- ProcessReceipt\n"
		local reported: { [string]: string } = {
			["src/server/Services/Shop/init.luau"] = assign,
			["src/shared/Infra/Marketplace.luau"] = "service:BindReceiptHandler(1, handle)\n",
			["src/client/Main.client.luau"] = 'service["ProcessReceipt"] = nil\n',
		}
		for path, source in reported do
			local found = ReceiptGuard.checkCallbacks({ Files.fromSource(path, source) })
			expectEqual(#found, 1, path)
			expectEqual(found[1].path, path, "path")
			expectEqual(found[1].rule, "receipts", "rule")
		end
		local allowed = {
			Files.fromSource("src/shared/Infra/ReceiptDesk.luau", assign),
			Files.fromSource("tests/shared/Infra/ReceiptDesk.spec.luau", assign),
			Files.fromSource("src/shared/Infra/Log.luau", "-- ProcessReceipt\n"),
		}
		expectEqual(#ReceiptGuard.checkCallbacks(allowed), 0, "allowed")
	end
)

return {}
