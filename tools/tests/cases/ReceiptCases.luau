--!strict
-- Tests for tools/lib/ReceiptGuard: Main answers for the receipts before anything that can throw.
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

return {}
