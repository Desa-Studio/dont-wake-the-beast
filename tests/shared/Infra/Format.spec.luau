--!strict
-- Tests for Format: how the screens write a number for the player, in US English.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Format = require(ReplicatedStorage.Shared.Infra.Format)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("Format.rate", function()
	it("keeps one decimal under 10, so that a small one does not read as nothing", function()
		local got = {}
		for index, value in { 0, 0.8, 1, 1.5, 2.4, 9.99, 12.8, 1234.5 } do
			got[index] = Format.rate(value)
		end

		expect(got).toEqual({ "0", "0.8", "1", "1.5", "2.4", "9.9", "12", "1,234" })
	end)
end)

describe("Format.thousands", function()
	it("separates thousands with commas", function()
		expect(Format.thousands(0)).toBe("0")
		expect(Format.thousands(999)).toBe("999")
		expect(Format.thousands(10000)).toBe("10,000")
		expect(Format.thousands(1234567)).toBe("1,234,567")
	end)

	it("drops decimals unless asked for them", function()
		expect(Format.thousands(999.9)).toBe("999")
		expect(Format.thousands(3.35, 1)).toBe("3.3")
		expect(Format.thousands(1234.56, 1)).toBe("1,234.5")
		-- Asked for decimals, it always writes that many, so a counter does not change width.
		expect(Format.thousands(3, 1)).toBe("3.0")
	end)

	it("throws on a negative number, NaN or infinity", function()
		for _, value in { -1, 0 / 0, math.huge } do
			expect(function()
				Format.thousands(value)
			end).toThrow("Format")
		end
	end)
end)
