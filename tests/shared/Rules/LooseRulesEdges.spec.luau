--!strict
-- Tests for LooseRules at the edge of the map: where the plaza narrows into the strips, and beside a rock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local LooseRules = require(ReplicatedStorage.Shared.Rules.LooseRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local STARTS: { WorldLayout.Point } = {
	{ x = 0, z = -62 },
	{ x = 90, z = -65 },
	{ x = -90, z = -65 },
	{ x = 100, z = -65 },
	{ x = -100, z = -65 },
	{ x = 180, z = -55 },
	{ x = -180, z = -55 },
}

-- Whether a beast that runs from `start`, `turns` ways and for `steps` tenths of a second each,
-- is ever out of the map.
local function getsOut(
	start: WorldLayout.Point,
	ground: LooseRules.Ground,
	turns: number,
	steps: number
): boolean
	for turn = 1, turns do
		local angle = turn * 2 * math.pi / turns + 0.01
		local at, heading = start, { x = math.cos(angle), z = math.sin(angle) }
		for _ = 1, steps do
			at, heading = LooseRules.run(at, heading, 0.1, ground)
			if not WorldLayout.isInside(at) then
				return true
			end
		end
	end
	return false
end

describe("LooseRules where the map narrows", function()
	it("never lets a loose beast out of the map, whichever way it runs", function()
		local ground = LooseRules.ground(1)
		for _, start in STARTS do
			expect({ start, getsOut(start, ground, 72, 100) }).toEqual({ start, false })
		end
	end)

	it("never lets out one that starts between a rock and the wall", function()
		-- A rock with 5 studs to the wall: less than the room of a beast on both sides of it.
		local rock = { center = { x = 90, z = -1000 }, size = { x = 16, z = 16 } }
		local ground: LooseRules.Ground = {
			bounds = WorldLayout.bounds(),
			outside = WorldLayout.outside(),
			rocks = { rock },
		}
		for x = 95, 100 do
			local start = { x = x, z = -1000 }
			expect({ start, getsOut(start, ground, 32, 60) }).toEqual({ start, false })
		end
	end)

	it("never lands a beast outside the map", function()
		local ground = LooseRules.ground(1)
		for _, start in STARTS do
			for turn = 1, 16 do
				local facing =
					{ x = math.cos(turn * math.pi / 8), z = math.sin(turn * math.pi / 8) }
				for _, side in { -1, 1 } do
					local landing = LooseRules.escape(start, facing, side, ground)
					expect(WorldLayout.isInside(landing)).toBe(true)
				end
			end
		end
	end)
end)
