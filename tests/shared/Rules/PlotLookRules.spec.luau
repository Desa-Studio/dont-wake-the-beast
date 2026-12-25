--!strict
-- Tests for PlotLookRules: which look a pen has after each rebirth, which one comes next, and when each
-- piece of a pen that is built again stands (spec 007, P1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local PlotLooks = require(ReplicatedStorage.Shared.Config.PlotLooks)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local World = require(ReplicatedStorage.Shared.Config.World)
local PlotLookRules = require(ReplicatedStorage.Shared.Rules.PlotLookRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("PlotLookRules looks", function()
	it("gives each rebirth the look of the spec", function()
		local looks = {}
		for rebirths = 0, #Rebirth.Steps do
			table.insert(looks, PlotLookRules.at(rebirths))
		end
		expect(looks).toEqual({ 1, 2, 3, 3, 4, 4, 5, 5, 5, 6, 6 })
	end)

	it("shows the first look on a plot whose rebirths nobody knows", function()
		expect(PlotLookRules.at(nil)).toBe(1)
		expect(PlotLookRules.at(-1)).toBe(1)
		expect(PlotLookRules.at(0 / 0)).toBe(1)
	end)

	it("keeps the last look past the last rebirth", function()
		expect(PlotLookRules.at(99)).toBe(#PlotLooks.Looks)
	end)

	it("says which rebirth changes the look next, and none after the last", function()
		local rebirths = {}
		for done = 0, #Rebirth.Steps do
			table.insert(rebirths, PlotLookRules.nextAt(done) or 0)
		end
		expect(rebirths).toEqual({ 1, 2, 4, 4, 6, 6, 9, 9, 9, 0, 0 })
	end)
end)

describe("PlotLookRules rebirths", function()
	it("tells a rebirth from an owner who comes in with theirs", function()
		expect(PlotLookRules.isRebirth(2, 3)).toBe(true)
		-- Their profile loads, somebody else gets the plot, or nothing changed.
		expect(PlotLookRules.isRebirth(0, 7)).toBe(false)
		expect(PlotLookRules.isRebirth(nil, 1)).toBe(false)
		expect(PlotLookRules.isRebirth(3, nil)).toBe(false)
		expect(PlotLookRules.isRebirth(3, 3)).toBe(false)
		expect(PlotLookRules.isRebirth(3, 2)).toBe(false)
	end)
end)

describe("PlotLookRules building", function()
	it("sinks what stood before what comes gets there", function()
		local gone = PlotLookRules.arrival(10) + PlotLooks.RiseSeconds / 2
		expect(PlotLookRules.left(10, 0)).toBe(1)
		expect(PlotLookRules.left(10, gone) < 1e-6).toBe(true)
		expect(PlotLookRules.left(10, PlotLookRules.arrival(10)) > 0.99).toBe(true)
	end)

	it("puts up the front first and the back last, all in the time of the spec", function()
		local front, middle, back = 0, World.PlotDepth / 2, World.PlotDepth
		expect(PlotLookRules.arrival(front)).toBe(0)
		expect(PlotLookRules.arrival(middle) > 0).toBe(true)
		expect(PlotLookRules.arrival(back) > PlotLookRules.arrival(middle)).toBe(true)
		local last = PlotLookRules.arrival(back) + PlotLooks.RiseSeconds
		expect(math.abs(last - PlotLooks.GrowSeconds) < 1e-9).toBe(true)
	end)

	it("counts what stands outside the plot as its edge", function()
		expect(PlotLookRules.arrival(-5)).toBe(PlotLookRules.arrival(0))
		expect(PlotLookRules.arrival(70)).toBe(PlotLookRules.arrival(World.PlotDepth))
	end)

	it("grows a piece from nothing to its whole size, a little past it on the way", function()
		local z = 20
		local starts = PlotLookRules.arrival(z)
		expect(PlotLookRules.grown(z, starts - 0.01)).toBe(0)
		expect(PlotLookRules.grown(z, starts + PlotLooks.RiseSeconds)).toBe(1)
		expect(PlotLookRules.grown(z, 60)).toBe(1)
		local most = 0
		for step = 0, 20 do
			local size = PlotLookRules.grown(z, starts + PlotLooks.RiseSeconds * step / 20)
			expect(size >= 0).toBe(true)
			most = math.max(most, size)
		end
		expect(most > 1.02 and most < 1.2).toBe(true)
	end)

	it("draws a rail out from its front as the building goes by", function()
		local front, back = 2, 49
		local starts = PlotLookRules.arrival(front)
		local ends = PlotLookRules.arrival(back) + PlotLooks.RiseSeconds
		expect(PlotLookRules.stretched(front, back, starts)).toBe(0)
		expect(PlotLookRules.stretched(front, back, ends)).toBe(1)
		local half = PlotLookRules.stretched(front, back, (starts + ends) / 2)
		expect(math.abs(half - 0.5) < 1e-9).toBe(true)
		expect(PlotLookRules.stretched(front, back, 60)).toBe(1)
	end)
end)
