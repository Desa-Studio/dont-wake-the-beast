--!strict
-- Tests for ReceiptDesk: from the first line of the server no receipt is acknowledged by itself
-- (decision D86).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ReceiptDesk = require(ReplicatedStorage.Shared.Infra.ReceiptDesk)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet
local INFO = table.freeze({ PurchaseId = "p1", PlayerId = 7, ProductId = 101 })

describe("ReceiptDesk", function()
	it("says not yet until somebody takes the receipts", function()
		-- Reason: stands in for MarketplaceService, whose callback is written and never read.
		local service: any = {}
		local desk = ReceiptDesk.open(service)
		expect(service.ProcessReceipt(INFO)).toBe(NOT_YET)

		local got: unknown = nil
		desk.take(function(info: { [string]: any }): boolean
			got = info
			return true
		end)

		expect(service.ProcessReceipt(INFO)).toBe(GRANTED)
		expect(got).toBe(INFO)
	end)

	it("says not yet to anything but true, and to a handler that throws", function()
		local service: any = {}
		local desk = ReceiptDesk.open(service)
		for _, answer in { false, "true", 1 } :: { any } do
			desk.take(function(): boolean
				return answer
			end)
			expect(service.ProcessReceipt(INFO)).toBe(NOT_YET)
		end

		desk.take(function(): boolean
			error("the shop failed")
		end)
		expect(service.ProcessReceipt(INFO)).toBe(NOT_YET)
	end)
end)
