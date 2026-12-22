--!strict
-- Tests for PatrolRules: where a wild beast is on its patrol at any time, which way it goes and
-- whether it reaches a player (decision D80).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PatrolRules = require(ReplicatedStorage.Shared.Rules.PatrolRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local CENTER = { x = 10, z = -900 }
local LENGTH = 80
local SECONDS = 10

-- The x of a patrol of phase 0 around CENTER at `now`.
local function xAt(now: number): number
	return PatrolRules.positionAt(CENTER, LENGTH, SECONDS, 0, now).x
end

describe("PatrolRules.positionAt", function()
	it("goes to one end and back in its seconds", function()
		local got = { xAt(0), xAt(2.5), xAt(5), xAt(7.5), xAt(10), xAt(12.5) }

		expect(got).toEqual({ -30, 10, 50, 10, -30, 10 })
		expect(PatrolRules.positionAt(CENTER, LENGTH, SECONDS, 0, 3).z).toBe(CENTER.z)
	end)

	it("starts its phase, a share of the way there and back, ahead", function()
		expect(PatrolRules.positionAt(CENTER, LENGTH, SECONDS, 0.25, 0).x).toBe(10)
		expect(PatrolRules.positionAt(CENTER, LENGTH, SECONDS, 0.5, 5).x).toBe(-30)
	end)
end)

describe("PatrolRules.directionAt", function()
	it("points to +x on the way there and to -x on the way back", function()
		expect(PatrolRules.directionAt(SECONDS, 0, 2)).toBe(1)
		expect(PatrolRules.directionAt(SECONDS, 0, 7)).toBe(-1)
		expect(PatrolRules.directionAt(SECONDS, 0.5, 2)).toBe(-1)
	end)
end)

describe("PatrolRules.inReach", function()
	it("is in reach at 6 studs and out at 7", function()
		local beast = { x = 0, z = 0 }

		expect(PatrolRules.inReach(beast, { x = 6, z = 0 }, 6)).toBe(true)
		expect(PatrolRules.inReach(beast, { x = 0, z = -7 }, 6)).toBe(false)
		expect(PatrolRules.inReach(beast, { x = 5, z = 5 }, 6)).toBe(false)
	end)
end)
