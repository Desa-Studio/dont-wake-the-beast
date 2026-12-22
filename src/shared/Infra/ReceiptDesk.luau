--!strict
-- ReceiptDesk: answers Roblox for every receipt from the first line of the server (decision D86).
-- Without a ProcessReceipt Roblox acknowledges what players paid by itself, and it never comes
-- back; so Main opens this before anything that can throw, a broken config included, and this module
-- requires nothing. tools/arch checks both. Until somebody takes the receipts, the answer is not yet.

-- Handles the receipt Roblox sent, as it came; only `true` closes it. May yield.
export type Handler = (info: { [string]: any }) -> boolean
export type Desk = { read take: (handler: Handler) -> () }

local ReceiptDesk = {}

-- Assigns ProcessReceipt on `service` and returns how to take the receipts. Main calls it once.
-- Reason: the callback of a service is written, and in a test the service is a table.
function ReceiptDesk.open(service: any): Desk
	local handler: Handler? = nil
	service.ProcessReceipt = function(info: { [string]: any }): Enum.ProductPurchaseDecision
		local isDone, answer = false, nil :: unknown
		if handler then
			isDone, answer = pcall(handler, info)
		end
		return if isDone and answer == true
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return table.freeze({
		take = function(newHandler: Handler)
			handler = newHandler
		end,
	})
end

return ReceiptDesk
