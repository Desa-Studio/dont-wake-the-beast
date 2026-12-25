--!strict
-- Tests for StandRules.follow and fullness: a circle that is of no plot, such as that of the night peddler (spec
-- 009, K), opens its window as those of the plots do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stands = require(ReplicatedStorage.Shared.Config.Stands)
local StandRules = require(ReplicatedStorage.Shared.Rules.StandRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local AT = { x = 25, z = -35 }

local function look(now: number, current: string?): StandRules.Look
	-- Reason: the open panel arrives as a plain text.
	return { at = AT, now = now, isBusy = false, current = current } :: any
end

describe("StandRules.follow", function()
	it(
		"opens for who stops in the circle, fills it meanwhile and closes when they leave",
		function()
			local state = StandRules.follow(StandRules.away, "Peddler", look(0))
			expect(StandRules.fullness(state, Stands.OpenSeconds / 2)).toBeCloseTo(0.5)

			local opened, act = StandRules.follow(state, "Peddler", look(Stands.OpenSeconds))
			expect(act).toBe("open")
			expect(StandRules.fullness(opened, 60)).toBe(1)

			local gone, after = StandRules.follow(opened, nil, look(2, "Peddler"))
			expect(after).toBe("close")
			expect(StandRules.fullness(gone, 60)).toBe(0)
		end
	)
end)
