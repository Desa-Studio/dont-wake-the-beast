--!strict
-- Tests for TripEndRules: which cause a lost trip names, who is comforted and what a close call pays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripEndRules = require(ReplicatedStorage.Shared.Rules.TripEndRules)
local TripTypes = require(ReplicatedStorage.Shared.Types.Trip)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Hit = { hazard: TripTypes.Hazard, points: number }

-- The cause and the count that `hits` leave.
local function blame(hits: { Hit }): { any }
	local tally: TripEndRules.Tally = {}
	for _, hit in hits do
		TripEndRules.note(tally, hit.hazard, hit.points)
	end
	return { TripEndRules.causeOf(tally) }
end

describe("TripEndRules.causeOf", function()
	it("blames the Speed of a trip without a hazard", function()
		expect(blame({})).toEqual({ "speed", 0 })
	end)

	it("blames the bumps of three potholes and a jump, and counts them", function()
		expect(blame({
			{ hazard = "pothole", points = 8 },
			{ hazard = "jump", points = 5 },
			{ hazard = "pothole", points = 8 },
			{ hazard = "pothole", points = 8 },
		})).toEqual({ "bumps", 3 })
	end)

	it("counts a rock and a pothole as bumps alike", function()
		expect(blame({ { hazard = "rock", points = 12 }, { hazard = "pothole", points = 8 } })).toEqual({
			"bumps",
			2,
		})
	end)

	it("blames what took the most and not what hit the most", function()
		expect(blame({
			{ hazard = "ram", points = 20 },
			{ hazard = "jump", points = 5 },
			{ hazard = "jump", points = 5 },
		})).toEqual({ "rams", 1 })
	end)

	it("blames the Speed when the hazards took little", function()
		expect(blame({ { hazard = "pothole", points = 8 }, { hazard = "jump", points = 5 } })).toEqual({
			"speed",
			0,
		})
	end)
end)

describe("TripEndRules.gotFar", function()
	local HOME = { x = 0, z = 0 }
	it("is true from 40 studs closer to home, and false for less or for the wrong way", function()
		local from = { x = 0, z = -200 }
		expect(TripEndRules.gotFar(from, { x = 0, z = -160 }, HOME)).toBe(true)
		expect(TripEndRules.gotFar(from, { x = 0, z = -190 }, HOME)).toBe(false)
		expect(TripEndRules.gotFar(from, { x = 0, z = -300 }, HOME)).toBe(false)
	end)
end)

describe("TripEndRules prizes", function()
	it("comforts with ten seconds of the treadmill of the player", function()
		expect({ TripEndRules.comfort(0), TripEndRules.comfort(10) }).toEqual({ 50, 3000 })
	end)

	it("pays half a minute of the beast that arrived just in time", function()
		expect(TripEndRules.closeCoins({ species = "meadow_common" })).toBe(30)
	end)

	it("calls close six seconds or less", function()
		expect({ TripEndRules.isClose(6), TripEndRules.isClose(6.1) }).toEqual({ true, false })
	end)
end)
