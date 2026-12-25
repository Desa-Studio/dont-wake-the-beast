--!strict
-- Tests for the way to a giant (R011-AK): from any plot and from the far end of Meadow, a new player who goes round
-- what is solid gets to the first two with time to calm them, and what Rules/GiantRules reckons is never less
-- than that way: nobody is sent to one they do not get to.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Giant = require(ReplicatedStorage.Shared.Config.Giant)
local Tutorial = require(ReplicatedStorage.Shared.Config.Tutorial)
local World = require(ReplicatedStorage.Shared.Config.World)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local MovementRules = require(ReplicatedStorage.Shared.Rules.MovementRules)
local PathRules = require(ReplicatedStorage.Shared.Rules.PathRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local NEW = MovementRules.walkSpeed(0)
-- From the notice until it is too late for one player to calm it alone.
local MOST_SECONDS = Giant.StirSeconds + Giant.WakeSeconds - Giant.GoalSeconds

type Start = { read name: string, read at: WorldLayout.Point }

local function starts(): { Start }
	local found: { Start } = {}
	for index = 1, World.PlotCount do
		local spawn = WorldLayout.plot(index).spawn
		table.insert(found, { name = `plot {index}`, at = spawn })
	end
	local strip = WorldLayout.biome("Meadow")
	for _, side in { -1, 0, 1 } do
		local at = { x = side * 70, z = -(strip.start + 0.9 * strip.length) }
		table.insert(found, { name = `far end {side}`, at = at })
	end
	return found
end

describe("The way to a giant", function()
	local blocks = PathRules.blocks(PathRules.fixed(), Tutorial.WayRoom)

	for _, name in { "Tortoise", "Bull" } do
		it(`gets a new player to the {name} in time from everywhere they go`, function()
			for _, start in starts() do
				local here = Vector3.new(start.at.x, 3, start.at.z)
				local spot = GiantRules.nearestSpot(name, here)
				local way = PathRules.around(start.at, { x = spot.X, z = spot.Y }, blocks)
				local walk = PathRules.lengthOf(way) / NEW
				local reckoned = GiantRules.secondsTo(name, here, NEW)
				expect({ start.name, PathRules.isOpen(way, blocks) }).toEqual({ start.name, true })
				expect({ start.name, walk, walk <= reckoned }).toEqual({ start.name, walk, true })
				expect({ start.name, reckoned, reckoned <= MOST_SECONDS }).toEqual({
					start.name,
					reckoned,
					true,
				})
			end
		end)
	end
end)
