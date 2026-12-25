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

describe("Format.short", function()
	it("keeps up to four digits whole and shortens the rest", function()
		local got = {}
		for index, value in { 0, 999, 1240, 9999, 10000, 12500, 176663, 3200000, 1250000000 } do
			got[index] = Format.short(value)
		end

		expect(got).toEqual({
			"0",
			"999",
			"1,240",
			"9,999",
			"10K",
			"12.5K",
			"176.6K",
			"3.2M",
			"1.2B",
		})
	end)

	it("writes a price whole under a million and shortened from there", function()
		expect(Format.price(750000)).toBe("750,000")
		expect(Format.price(5000000)).toBe("5M")
		expect(Format.price(32000000)).toBe("32M")
		expect(Format.priceUp(38800)).toBe("38,800")
		expect(Format.priceUp(0.5)).toBe("1")
		-- What is missing is never less than it says.
		expect(Format.priceUp(31999500)).toBe("32M")
	end)

	it("never says that the player has or misses less than it is", function()
		-- What they have, rounded down; what they miss, up.
		expect(Format.short(19999)).toBe("19.9K")
		expect(Format.short(999999)).toBe("999.9K")
		expect(Format.shortUp(12001)).toBe("12.1K")
		expect(Format.shortUp(149.2)).toBe("150")
		expect(Format.shortUp(12000)).toBe("12K")
		expect(Format.shortUp(999999)).toBe("1M")
	end)

	it("throws on what is not an amount", function()
		for _, value in { -1, 0 / 0, math.huge } do
			expect(function()
				Format.short(value)
			end).toThrow("Format")
		end
	end)
end)

describe("Format.progress", function()
	it("gives the goal the decimals it needs, and never looks done before it is", function()
		local got = {}
		for index, pair in
			{ { 1249999, 1250000 }, { 500000, 1250000 }, { 12650, 150000 }, { 1500, 2000 } }
		do
			got[index] = table.concat({ Format.progress(pair[1], pair[2]) }, " / ")
		end

		expect(got).toEqual({ "1.24M / 1.25M", "500K / 1.25M", "12.6K / 150K", "1,500 / 2,000" })
		expect({ Format.progress(1250000, 1250000) }).toEqual({ "1.25M", "1.25M" })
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

describe("Format.clock", function()
	it("writes minutes and seconds, and says 0:00 only at the end", function()
		expect(Format.clock(125)).toBe("2:05")
		expect(Format.clock(59.2)).toBe("1:00")
		expect(Format.clock(0.3)).toBe("0:01")
		expect(Format.clock(0)).toBe("0:00")
	end)
end)

describe("Format.name", function()
	it("leaves alone a name of twelve letters or fewer", function()
		expect({ Format.name("Ana"), Format.name("Mango_Man123") }).toEqual({
			"Ana",
			"Mango_Man123",
		})
	end)

	it("ends a longer one in dots, twelve letters in all", function()
		expect(Format.name("Wonderful_Mango_Man1")).toBe("Wonderful_M…")
	end)

	it("counts letters and not bytes", function()
		expect({ Format.name("ñandúñandúñu"), Format.name("ñandúñandúñandú") }).toEqual({
			"ñandúñandúñu",
			"ñandúñandúñ…",
		})
	end)
end)

describe("Format.clock", function()
	it("writes minutes and seconds, rounded up", function()
		expect({ Format.clock(65), Format.clock(33.2), Format.clock(0) }).toEqual({
			"1:05",
			"0:34",
			"0:00",
		})
	end)
end)

describe("Format.wait", function()
	it("says the two largest units of what is left, without zeros at the end", function()
		local waits = {}
		for _, seconds in { 28800, 27120, 3600, 3599, 600, 580, 60, 40, 1 } do
			table.insert(waits, Format.wait(seconds))
		end
		expect(waits).toEqual({
			"8h",
			"7h 32m",
			"1h",
			"59m 59s",
			"10m",
			"9m 40s",
			"1m",
			"40s",
			"1s",
		})
	end)

	it("never says that nothing is left while something is", function()
		expect({ Format.wait(0.2), Format.wait(0), Format.wait(3600.5) }).toEqual({
			"1s",
			"0s",
			"1h",
		})
	end)
end)
