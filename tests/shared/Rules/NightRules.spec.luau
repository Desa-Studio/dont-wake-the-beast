--!strict
-- Tests for NightRules: when each night comes, what moment of it an instant is and which kind it is
-- (spec 007, J1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A real server time, 2026-12-24 at a whole five minutes, and the number of the night that starts then.
local START = 1798128000
local INDEX = START / 300

-- The first night from INDEX on of `kind`, and when it starts.
local function nightOf(kind: NightRules.Kind): (number, number)
	for index = INDEX, INDEX + 200 do
		if NightRules.kindOf(index) == kind then
			return index, index * 300
		end
	end
	error(`no {kind} night in 200`)
end

describe("NightRules.at", function()
	it("starts a night at every whole five minutes of the clock", function()
		expect(NightRules.at(START).startsAt).toBe(START)
		expect(NightRules.at(START + 299).startsAt).toBe(START + 300)
		expect(NightRules.at(START + 300).index).toBe(INDEX + 1)
	end)

	it("goes through the phases of a night at their seconds", function()
		local _, start = nightOf("Normal")
		local phases = {}
		for _, second in { -16, -15, -1, 0, 2, 3, 19, 20, 22, 23 } do
			table.insert(phases, NightRules.at(start + second).phase)
		end
		expect(phases).toEqual({
			"Day",
			"Warning",
			"Warning",
			"Falling",
			"Falling",
			"Deep",
			"Deep",
			"Dawn",
			"Dawn",
			"Day",
		})
	end)

	it("says how much of the phase went by, from 0 to 1", function()
		local _, start = nightOf("Normal")
		expect(NightRules.at(start).share).toBe(0)
		expect(NightRules.at(start + 1.5).share).toBeCloseTo(0.5)
		expect(NightRules.at(start - 7.5).share).toBeCloseTo(0.5)
		expect(NightRules.at(start + 21.5).share).toBeCloseTo(0.5)
	end)

	it("keeps the kind of the night until its dawn is over, then looks at the next one", function()
		local index, start = nightOf("Golden")
		expect(NightRules.at(start + 22).index).toBe(index)
		expect(NightRules.at(start + 22).kind).toBe("Golden")
		expect(NightRules.at(start + 23).index).toBe(index + 1)
		expect(NightRules.at(start + 23).startsAt).toBe(start + 300)
	end)

	it("makes a Long Nap last 40 s", function()
		local _, start = nightOf("Long")
		expect(NightRules.at(start).endsAt).toBe(start + 40)
		expect(NightRules.at(start + 39).phase).toBe("Deep")
		expect(NightRules.at(start + 40).phase).toBe("Dawn")
	end)
end)

describe("NightRules.isAsleep", function()
	it("is true from the first second of the night to its dawn", function()
		local _, start = nightOf("Normal")
		local seen = {}
		for _, second in { -1, 0, 10, 19.9, 20, 100 } do
			table.insert(seen, NightRules.isAsleep(start + second))
		end
		expect(seen).toEqual({ false, true, true, true, false, false })
	end)
end)

describe("NightRules.kindOf", function()
	it(
		"gives a Golden Moon every other night, 20 % Long Nap and 30 % normal nights in 1,000",
		function()
			local counts: { [string]: number } = { Normal = 0, Golden = 0, Long = 0 }
			for index = INDEX, INDEX + 999 do
				counts[NightRules.kindOf(index)] += 1
			end
			expect(math.abs(counts.Golden - 500) <= 30).toBe(true)
			expect(math.abs(counts.Long - 200) <= 30).toBe(true)
			expect(math.abs(counts.Normal - 300) <= 30).toBe(true)
		end
	)

	it(
		"has a Golden Moon at least every three nights, and never three in a row, for a month",
		function()
			local streak, last, longest = 0, nil :: boolean?, 0
			for index = INDEX, INDEX + 30 * 288 do
				local isMoon = NightRules.kindOf(index) == "Golden"
				streak = if isMoon == last then streak + 1 else 1
				last, longest = isMoon, math.max(longest, streak)
			end
			expect(longest).toBe(2)
		end
	)

	it("gives the same night the same kind", function()
		for index = INDEX, INDEX + 20 do
			expect(NightRules.kindOf(index)).toBe(NightRules.kindOf(index))
		end
	end)

	it("never makes a Long Nap of a night that brings a Legendary", function()
		for index = INDEX, INDEX + 499 do
			if NightRules.bringsLegendary(index) then
				expect(NightRules.kindOf(index)).never.toBe("Long")
			end
		end
	end)
end)

describe("NightRules.bringsStray", function()
	it("is every other night", function()
		for index = INDEX, INDEX + 5 do
			expect(NightRules.bringsStray(index)).never.toBe(NightRules.bringsStray(index + 1))
		end
	end)
end)

describe("NightRules.bringsLegendary", function()
	it("leaves 600 and 900 s in turns between one and the next", function()
		local gaps, last = {}, nil :: number?
		for index = INDEX, INDEX + 20 do
			if NightRules.bringsLegendary(index) then
				if last then
					table.insert(gaps, (index - last) * 300)
				end
				last = index
			end
		end
		for at = 2, #gaps do
			expect(gaps[at] + gaps[at - 1]).toBe(1500)
			expect(gaps[at] == 600 or gaps[at] == 900).toBe(true)
		end
		expect(#gaps >= 6).toBe(true)
	end)
end)

describe("NightRules.dusk", function()
	local function duskAt(second: number): number
		local _, start = nightOf("Normal")
		return NightRules.dusk(NightRules.at(start + second))
	end

	it("comes over the whole warning and stays until the dark is all over the map", function()
		expect(duskAt(-100)).toBe(0)
		expect(duskAt(-7.5)).toBeCloseTo(0.5)
		expect(duskAt(0)).toBeCloseTo(1)
		expect(duskAt(2.9)).toBeCloseTo(1)
		expect(duskAt(10)).toBe(0)
		expect(duskAt(21)).toBe(0)
	end)
end)

describe("NightRules.darkness", function()
	-- How dark it is at `second` of a normal night, `along` the map: 0 at the plaza and 1 at its end.
	local function darkAt(second: number, along: number): number
		local _, start = nightOf("Normal")
		return NightRules.darkness(NightRules.at(start + second), along)
	end

	it("is none by day and all of it in the deep of the night", function()
		expect({ darkAt(-100, 0), darkAt(-100, 1) }).toEqual({ 0, 0 })
		expect({ darkAt(10, 0), darkAt(10, 1) }).toEqual({ 1, 1 })
	end)

	it("has none in the warning, whose sky is another", function()
		expect({ darkAt(-7.5, 0), darkAt(-0.01, 0), darkAt(-7.5, 1) }).toEqual({ 0, 0, 0 })
	end)

	it("falls on the plaza first and on the end of the map last", function()
		expect(darkAt(1, 0)).toBeCloseTo(1)
		expect(darkAt(1, 1)).toBeCloseTo(0)
		expect(darkAt(2.99, 1) > 0.95).toBe(true)
	end)

	it("dawns from the plaza to the end of the map", function()
		expect(darkAt(21, 0)).toBeCloseTo(0)
		expect(darkAt(21, 1)).toBeCloseTo(1)
		expect(darkAt(22.99, 1) < 0.05).toBe(true)
	end)
end)

describe("NightRules.edge", function()
	it("crosses the map as the night falls and as it dawns, and is nowhere else", function()
		local _, start = nightOf("Normal")
		local function edgeAt(second: number): number?
			return NightRules.edge(NightRules.at(start + second))
		end
		expect(edgeAt(-1)).toBeNil()
		expect(edgeAt(0)).toBeCloseTo(0)
		expect(edgeAt(1)).toBeCloseTo(0.5)
		expect(edgeAt(2.5)).toBeNil()
		expect(edgeAt(10)).toBeNil()
		expect(edgeAt(21)).toBeCloseTo(0.5)
	end)
end)

describe("NightRules.nextLegendaryAt", function()
	it("is the dawn of the next night that brings one, and moves on once it came", function()
		local index = INDEX
		while not NightRules.bringsLegendary(index) do
			index += 1
		end
		local dawn = index * 300 + 20
		expect(NightRules.nextLegendaryAt(dawn - 1)).toBe(dawn)
		local gap = NightRules.nextLegendaryAt(dawn) - dawn
		expect(gap == 600 or gap == 900).toBe(true)
	end)
end)

describe("NightRules.mutationFactor", function()
	it("is 3 from a Golden Moon to the next night and 1 in any other", function()
		local index, start = nightOf("Golden")
		expect(NightRules.mutationFactor(start + 20)).toBe(3)
		expect(NightRules.mutationFactor(start + 299)).toBe(3)
		if NightRules.kindOf(index + 1) ~= "Golden" then
			expect(NightRules.mutationFactor(start + 300)).toBe(1)
		end
		local _, normal = nightOf("Normal")
		expect(NightRules.mutationFactor(normal + 20)).toBe(1)
	end)
end)

describe("NightRules.moonOf", function()
	it("is the night of the Golden Moon until the next one, and nil in any other", function()
		local index, start = nightOf("Golden")
		expect(NightRules.moonOf(start)).toBe(index)
		expect(NightRules.moonOf(start + 299)).toBe(index)
		local _, normal = nightOf("Normal")
		expect(NightRules.moonOf(normal + 20)).toBeNil()
	end)
end)
