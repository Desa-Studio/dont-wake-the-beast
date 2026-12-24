--!strict
-- Tests for CartModels: the models of the carts fit the bodies the server gives them (spec 005).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local CartModels = require(ReplicatedStorage.Shared.Config.CartModels)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("CartModels", function()
	it("has a model for every cart", function()
		for index in Carts.Carts do
			expect({ index, CartModels[index] ~= nil }).toEqual({ index, true })
		end
	end)

	for index, model in CartModels do
		local look = CartLooks.Looks[index]

		it(`rolls cart {index} on the ground its body rests on`, function()
			expect(#model.Wheels >= 2).toBe(true)
			for _, wheel in model.Wheels do
				expect(wheel.Pivot.Y - wheel.Radius).toBeCloseTo(-look.Size.Y / 2, 3)
			end
		end)

		it(`has a step of damage of cart {index} for each share of its cage`, function()
			expect(#model.Damage).toBe(#CartLooks.DamageAt)
		end)

		it(`ends the bar of cart {index} in the hands`, function()
			expect(model.Grip.Size.X / 2 >= CartLooks.HandAt.X).toBe(true)
			expect(math.abs(model.Tongue.Offset.Z) < CartLooks.TongueLength).toBe(true)
		end)
	end
end)
