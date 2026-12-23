--!strict
-- Tests for ZoneRules: which zones a step on the ground walks into.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Two zones 10 by 4 studs, one behind the other along z.
local ZONES: { WorldLayout.Zone } = {
	{ center = { x = 0, z = 0 }, size = { x = 10, z = 4 } },
	{ center = { x = 0, z = -10 }, size = { x = 10, z = 4 } },
}

describe("ZoneRules.entered", function()
	it("reports a zone the step walks into", function()
		expect(ZoneRules.entered({ x = 0, z = 5 }, { x = 1, z = 0 }, ZONES)).toEqual({ 1 })
	end)

	it("reports nothing for a step that stays inside a zone", function()
		expect(ZoneRules.entered({ x = -3, z = 1 }, { x = 3, z = -1 }, ZONES)).toEqual({})
	end)

	it("catches a zone crossed between two points outside it, as at sprint speed", function()
		expect(ZoneRules.entered({ x = 2, z = 3 }, { x = 2, z = -3 }, ZONES)).toEqual({ 1 })
		expect(ZoneRules.entered({ x = 0, z = 5 }, { x = 0, z = -15 }, ZONES)).toEqual({ 1, 2 })
	end)

	it("reports nothing for a step that misses every zone", function()
		expect(ZoneRules.entered({ x = 6, z = 5 }, { x = 6, z = -15 }, ZONES)).toEqual({})
		expect(ZoneRules.entered({ x = -20, z = 0 }, { x = -6, z = 0 }, ZONES)).toEqual({})
	end)
end)

describe("ZoneRules.entered into a buffer", function()
	it("empties the buffer it is given, fills it and returns it", function()
		local buffer = { 99, 98 }

		local found = ZoneRules.entered({ x = 0, z = 5 }, { x = 0, z = -15 }, ZONES, buffer)

		expect(found).toBe(buffer)
		expect(buffer).toEqual({ 1, 2 })
	end)
end)

describe("ZoneRules.grown", function()
	it(
		"widens every zone by the room on each side and leaves the given ones as they were",
		function()
			local zones: { WorldLayout.Zone } =
				{ { center = { x = 5, z = -9 }, size = { x = 6, z = 8 } } }

			local wider = ZoneRules.grown(zones, 1.5)

			expect(wider).toEqual({ { center = { x = 5, z = -9 }, size = { x = 9, z = 11 } } })
			expect(zones[1].size).toEqual({ x = 6, z = 8 })
		end
	)
end)

describe("ZoneRules.gap", function()
	it("is the distance from the nearest point of the step", function()
		local from, to = { x = -13, z = 0 }, { x = 13, z = 0 }

		expect(ZoneRules.gap({ x = 2, z = 5 }, from, to)).toBe(5)
		expect(ZoneRules.gap({ x = 16, z = -4 }, from, to)).toBe(5)
		expect(ZoneRules.gap({ x = -16, z = 4 }, from, to)).toBe(5)
	end)

	it("is the distance from the point of a step that went nowhere", function()
		local at = { x = 1, z = 1 }

		expect(ZoneRules.gap({ x = 4, z = 5 }, at, at)).toBe(5)
	end)
end)
