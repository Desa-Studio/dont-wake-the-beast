--!strict
-- Tests for the room each beast is given in a pen: PenView/Bodies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Creatures = require(ReplicatedStorage.Shared.Config.Creatures)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local PenWalk = require(ReplicatedStorage.Shared.Config.PenWalk)
local PenLayoutRules = require(ReplicatedStorage.Shared.Rules.PenLayoutRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: a submodule of a controller, which its peers do not see.
local Bodies = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.PenView.Bodies) :: any

describe("Bodies.of", function()
	it(
		"holds a creature standing and asleep, with any mutation, as big as it is drawn there",
		function()
			for species, creature in Creatures do
				local body, shrink = Bodies.of(1, species, nil, Creatures)
				local dresses: { any } = { creature }
				for _, variant in creature.Variants or {} do
					table.insert(dresses, variant)
				end
				for _, dress in dresses do
					for _, size in { dress.FarStandSize, dress.FarSleepSize } do
						expect(body.wide + 1e-3).toBeGreaterThanOrEqual(size.X * shrink)
						expect(body.long + 1e-3).toBeGreaterThanOrEqual(size.Z * shrink)
					end
				end
			end
		end
	)

	it(
		"grows with the size of the beast, and takes one it does not know for a normal one",
		function()
			local normal = Bodies.of(1, "meadow_rare", nil, Creatures)
			local large = Bodies.of(1, "meadow_rare", "Large", Creatures)
			local unknown = Bodies.of(1, "meadow_rare", "Tiny", Creatures)
			expect(large.long).toBeCloseTo(normal.long * 1.25, 5)
			expect(unknown).toEqual(normal)
		end
	)

	it("says how much smaller a giant is drawn in a pen", function()
		local _, normal = Bodies.of(1, "meadow_common", nil, Creatures)
		expect(normal).toBe(1)
		local giant, shrink = Bodies.of(1, "swamp_legendary", "Large", Creatures)
		expect(shrink).toBeLessThan(1)
		expect(giant.long).toBeLessThanOrEqual(PenWalk.MostLong + 1e-6)
		expect(giant.wide).toBeLessThanOrEqual(PenWalk.MostWide + 1e-6)
	end)
end)

describe("Bodies.of in a full pen", function()
	it("gives a full pen of large ones of any species a place each, also of blocks", function()
		for species in BeastLook.Species do
			local bodies = {}
			for slot = 1, Economy.PenMax do
				table.insert(bodies, (Bodies.of(slot, species, "Large", Creatures)))
			end
			local layout = PenLayoutRules.layout(1, bodies)
			for slot = 1, Economy.PenMax do
				expect(layout.seats[slot]).toBeDefined()
			end
		end
	end)
end)
