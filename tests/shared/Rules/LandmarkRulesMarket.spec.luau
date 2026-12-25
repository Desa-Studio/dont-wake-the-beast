--!strict
-- Tests for where the market of the plaza stands: nobody gets stuck behind it (spec 009, M).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local MapPieces = require(ReplicatedStorage.Shared.Config.MapPieces)
local Config = require(ReplicatedStorage.Shared.Config.World)
local LandmarkRules = require(ReplicatedStorage.Shared.Rules.LandmarkRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ZoneRules = require(ReplicatedStorage.Shared.Rules.ZoneRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The ground between the wall of the plaza and the front of the stalls of the market, out to its side wall.
local function behindStalls(): WorldLayout.Zone
	local left, right, front = -WorldLayout.rowWidth() / 2, -math.huge, -math.huge
	for _, landmark in Landmarks do
		if string.match(landmark.Piece, "^Stall") then
			for _, box in LandmarkRules.boxes({ landmark }, MapPieces) do
				right = math.max(right, box.center.X + box.size.X / 2)
				front = math.max(front, box.center.Z + box.size.Z / 2)
			end
		end
	end
	local back = -Config.PlazaDepth
	return {
		center = { x = (left + right) / 2, z = (back + front) / 2 },
		size = { x = right - left, z = front - back },
	}
end

describe("LandmarkRules and the market", function()
	-- A small character is a stud wide: this far from everything, its middle fits.
	local solids = ZoneRules.grown(LandmarkRules.solids(nil, Landmarks, MapPieces), 0.5)
	local market = behindStalls()
	local left = market.center.x - market.size.x / 2 + 0.5
	local right = market.center.x + market.size.x / 2 - 0.5

	it("leaves no room for a player behind the stalls nor between two of them", function()
		local deep = market.size.z / 2 - 0.5
		local holes = 0
		for x = left, right, 0.5 do
			for z = market.center.z - deep, market.center.z + deep, 0.5 do
				holes += if ZoneRules.isClear({ x = x, z = z }, solids) then 1 else 0
			end
		end
		expect(holes).toBe(0)
	end)

	it("lets who stands anywhere in it walk straight home", function()
		local front = -Config.PlazaDepth / 2
		local held = 0
		for x = left, right, 0.5 do
			local isHeld = false
			-- From the side of the pens to the wall: once something is there, nobody fits behind it.
			for z = front, -Config.PlazaDepth + 0.5, -0.5 do
				local isClear = ZoneRules.isClear({ x = x, z = z }, solids)
				isHeld = isHeld or not isClear
				held += if isHeld and isClear then 1 else 0
			end
		end
		expect(held).toBe(0)
	end)
end)
