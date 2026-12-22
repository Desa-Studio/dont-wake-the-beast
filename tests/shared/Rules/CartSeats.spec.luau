--!strict
-- Tests for CartSeats: where the beasts of a cart sit so that whoever walks behind it sees them all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local CartLooks = require(ReplicatedStorage.Shared.Config.CartLooks)
local Carts = require(ReplicatedStorage.Shared.Config.Carts)
local CartSeats = require(ReplicatedStorage.Shared.Rules.CartSeats)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

describe("CartSeats", function()
	it("gives every cart one seat per slot, over its bed", function()
		for index, row in Carts.Carts do
			local size = CartLooks.Looks[index].Size
			local seats = CartSeats.of(size, row.Slots)
			expect(#seats).toBe(row.Slots)
			for _, seat in seats do
				expect(math.abs(seat.at.X) < size.X / 2).toBe(true)
				expect(math.abs(seat.at.Z) < size.Z / 2).toBe(true)
				expect(seat.at.Y >= size.Y / 2).toBe(true)
			end
		end
	end)

	it("puts no two beasts on the same spot: side by side, or a step higher in front", function()
		for index, row in Carts.Carts do
			local seats = CartSeats.of(CartLooks.Looks[index].Size, row.Slots)
			for i = 1, #seats do
				for j = i + 1, #seats do
					local a, b = seats[i], seats[j]
					if a.at.Z == b.at.Z then
						expect(math.abs(a.at.X - b.at.X) >= 2.4).toBe(true)
					else
						expect(a.at.Z < b.at.Z).toBe(true)
						expect(a.at.Y - b.at.Y >= CartLooks.StepRise - 0.001).toBe(true)
					end
				end
			end
		end
	end)

	it("stands every row on a step, the last one as high as the boards of the cart", function()
		local size = CartLooks.Looks[5].Size
		local steps = CartSeats.steps(size, 6)
		expect(#steps).toBe(3)
		expect(steps[1].height).toBeCloseTo(CartLooks.FloorRise + 2 * CartLooks.StepRise, 5)
		expect(steps[3].height).toBeCloseTo(CartLooks.FloorRise, 5)
		for _, seat in CartSeats.of(size, 6) do
			expect(seat.at.Y - size.Y / 2 >= CartLooks.FloorRise).toBe(true)
		end
	end)
end)
