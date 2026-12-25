--!strict
-- Tests for Config/Tantrums: every species of the game has the eye it opens before it wakes up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Beasts = require(ReplicatedStorage.Shared.Config.Beasts)
local Legendary = require(ReplicatedStorage.Shared.Config.Legendary)
local Tantrums = require(ReplicatedStorage.Shared.Config.Tantrums)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- How far two directions written with two decimals may be from square, or one of them from a length of 1.
local ROUNDED = 0.03

local ids: { string } = {}
for _, list in { Beasts, Legendary.Species } do
	for _, species in list do
		table.insert(ids, species.id)
	end
end

describe("the eyes of the tantrums", function()
	it("are of every species, and of no other", function()
		local named = {}
		for id in Tantrums.Eyes do
			table.insert(named, id)
		end
		table.sort(named)
		table.sort(ids)

		expect(named).toEqual(ids)
	end)

	it("look one way, and ahead across it", function()
		for id, eye in Tantrums.Eyes do
			local square = math.abs(eye.Out.Unit:Dot(eye.Ahead.Unit)) < ROUNDED
			local one = math.abs(eye.Out.Magnitude - 1) < ROUNDED
				and math.abs(eye.Ahead.Magnitude - 1) < ROUNDED

			expect({ id, square, one }).toEqual({ id, true, true })
		end
	end)

	it("are above the ground", function()
		for id, eye in Tantrums.Eyes do
			expect({ id, eye.At.Y > 0 }).toEqual({ id, true })
		end
	end)
end)
