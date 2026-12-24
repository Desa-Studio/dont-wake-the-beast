--!strict
-- Tests for the room each beast is given in a pen: PenView/Bodies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastsConfig = require(ReplicatedStorage.Shared.Config.Beasts)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: a submodule of a controller, which its peers do not see.
local Bodies = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.PenView.Bodies) :: any

describe("Bodies.of", function()
	it("holds a creature standing and asleep, with any mutation", function()
		for species, creature in Creatures do
			local body = Bodies.of(1, species, nil, Creatures)
			local dresses: { any } = { creature }
			for _, variant in creature.Variants or {} do
				table.insert(dresses, variant)
			end
			for _, dress in dresses do
				for _, size in { dress.FarStandSize, dress.FarSleepSize } do
					expect(body.wide).toBeGreaterThanOrEqual(size.X)
					expect(body.long).toBeGreaterThanOrEqual(size.Z)
				end
			end
		end
	end)

	it(
		"grows with the size of the beast, and takes one it does not know for a normal one",
		function()
			local normal = Bodies.of(1, "meadow_rare", nil, Creatures)
			expect(Bodies.of(1, "meadow_rare", "Large", Creatures).long).toBeCloseTo(
				normal.long * 1.25,
				5
			)
			expect(Bodies.of(1, "meadow_rare", "Tiny", Creatures)).toEqual(normal)
		end
	)

	it("gives room to every species, also to those drawn with blocks", function()
		for _, species in BeastsConfig do
			local body = Bodies.of(1, species.id, nil, Creatures)
			expect(body.wide).toBeGreaterThan(1)
			expect(body.long).toBeGreaterThan(2)
			expect(body.long).toBeLessThan(14)
		end
	end)
end)
