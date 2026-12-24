--!strict
-- Tests for ColossusRules: how many times its size a sleeping beast is drawn (spec 007, J4, H22).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local Wonders = require(ReplicatedStorage.Shared.Config.Wonders)
local ColossusRules = require(ReplicatedStorage.Shared.Rules.ColossusRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local COLOSSUS = Wonders.Colossus

describe("ColossusRules.scale", function()
	it("draws a Legendary at twice its size", function()
		expect(ColossusRules.scale("Legendary", Vector3.new(4, 5, 12))).toBe(COLOSSUS.Times)
	end)

	it("draws every other beast at its size", function()
		for _, rarity in { "Common", "Epic", "Plaid" } do
			expect(ColossusRules.scale(rarity, Vector3.new(4, 5, 12))).toBe(1)
		end
	end)

	it("leaves room to capture a wide one from its narrow side", function()
		for _, size in { Vector3.new(8, 5, 12), Vector3.new(14, 5, 9) } do
			local scale = ColossusRules.scale("Legendary", size)
			local side = math.min(size.X, size.Z) / 2 * scale
			expect(side <= Trip.CaptureDistance - COLOSSUS.Clear + 1e-4).toBe(true)
			expect(scale > 1).toBe(true)
		end
	end)

	it("never draws one smaller than it is", function()
		expect(ColossusRules.scale("Legendary", Vector3.new(30, 5, 30))).toBe(1)
	end)
end)
