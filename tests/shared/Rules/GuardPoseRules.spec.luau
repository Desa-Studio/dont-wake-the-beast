--!strict
-- Tests for GuardPoseRules: how the mother wakes up while the camera looks back, how she comes out on one
-- side as she gets near, and how far her shadow goes ahead of her (spec 009, L).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Look = require(ReplicatedStorage.Shared.Config.GuardLook)
local Guards = require(ReplicatedStorage.Shared.Config.Guards)
local GuardPoseRules = require(ReplicatedStorage.Shared.Rules.GuardPoseRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("GuardPoseRules.waking", function()
	it("sleeps, opens an eye and stands up, before she may run", function()
		expect(GuardPoseRules.waking(0)).toBe("Asleep")
		expect(GuardPoseRules.waking(Look.Waking.PeekAt)).toBe("Peek")
		expect(GuardPoseRules.waking(Look.Waking.UpAt)).toBe("Up")
		expect(Look.Waking.UpAt < Guards.LeastRiseSeconds).toBe(true)
	end)
end)

describe("GuardPoseRules.glance", function()
	it("turns to her and back in less than a second, and before she may run", function()
		local glance = Look.Glance
		local ends = glance.From + glance.In + glance.Hold + glance.Out
		expect(ends < 1 and ends <= Guards.LeastRiseSeconds).toBe(true)
		expect(GuardPoseRules.glance(0)).toBe(0)
		expect(GuardPoseRules.glance(glance.From + glance.In / 2)).toBeCloseTo(0.5)
		expect(GuardPoseRules.glance(glance.From + glance.In + 0.01)).toBe(1)
		expect(GuardPoseRules.glance(ends)).toBe(0)
		expect(GuardPoseRules.glance(ends + 5)).toBe(0)
	end)

	it("sees her get up", function()
		expect(GuardPoseRules.glance(Look.Waking.UpAt)).toBe(1)
	end)
end)

describe("GuardPoseRules.aside", function()
	it("is right behind them while far, and all the way out once she may bite", function()
		expect(GuardPoseRules.aside(Look.Aside.From + 1)).toBe(0)
		expect(GuardPoseRules.aside(Guards.ReachStuds)).toBe(1)
		expect(GuardPoseRules.aside(0)).toBe(1)
		local half = GuardPoseRules.aside((Look.Aside.From + Guards.ReachStuds) / 2)
		expect(half > 0.3 and half < 0.7).toBe(true)
	end)
end)

describe("GuardPoseRules.behind", function()
	it("shows her nearer than she is at the end, and never ahead of them", function()
		expect(GuardPoseRules.behind(Look.Aside.From + 5)).toBe(Look.Aside.From + 5)
		-- As near as that the camera, some 12 studs behind them, has her in front of it.
		expect(GuardPoseRules.behind(Guards.NearStuds) < 11).toBe(true)
		local last = math.huge
		for gap = Look.Aside.From, 0, -1 do
			local behind = GuardPoseRules.behind(gap)
			expect(behind >= 0 and behind <= last).toBe(true)
			last = behind
		end
	end)
end)

describe("GuardPoseRules.isBetween", function()
	it("covers them right behind, not beside them", function()
		local camera, prey = Vector3.new(0, 8, -12), Vector3.zero
		expect(GuardPoseRules.isBetween(Vector3.new(0, 0, -6), prey, camera, 12)).toBe(true)
		expect(GuardPoseRules.isBetween(Vector3.new(5, 0, -6), prey, camera, 12)).toBe(false)
	end)
end)

describe("GuardPoseRules.shadowAhead", function()
	it("reaches past the player before she does", function()
		local long = 12
		expect(GuardPoseRules.shadowAhead(200, long)).toBe(Look.Shadow.Ahead)
		for _, gap in { Look.Shadow.Full, 14, 10 } do
			local front = long / 2 + GuardPoseRules.shadowAhead(gap, long)
			expect(front >= gap + Look.Shadow.Past - 0.01).toBe(true)
		end
		expect(Look.Shadow.Full > Guards.ReachStuds + 5).toBe(true)
	end)
end)
