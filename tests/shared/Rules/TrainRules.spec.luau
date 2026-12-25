--!strict
-- Tests for TrainRules (J3-T1 of spec 007): what training is for: the next beast that turns Easy, by the
-- rules of the mark over it, or the Speed of the next rebirth.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local World = require(ReplicatedStorage.Shared.Config.World)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local TrainRules = require(ReplicatedStorage.Shared.Rules.TrainRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local MEADOW: { string } = { "Meadow" }

local function haulFrom(plot: number, speed: number, inCart: boolean?): HaulRules.Haul
	return {
		home = WorldLayout.plot(plot).delivery.center,
		speed = speed,
		inCart = inCart == true,
		riders = {},
		calms = 2,
		cage = 0,
		softGrip = 0,
		suspension = 0,
	}
end

-- What each species needs from plot 4 without a cart, looked for once.
local needs: { [string]: number } = {}
local function needOf(species: string): number?
	local need = needs[species] or TrainRules.needFor(haulFrom(4, 0), species)
	if need then
		needs[species] = need
	end
	return need
end

local function nextAt(speed: number, biomes: { string }, rebirths: number): TrainRules.Target?
	return TrainRules.next(speed, biomes, rebirths, needOf)
end

-- The goal of a player who did `rebirths`; it must have one.
local function goalAt(speed: number, biomes: { string }, rebirths: number): TrainRules.Target
	return assert(nextAt(speed, biomes, rebirths), "expected a goal")
end

describe("TrainRules.needFor", function()
	it(
		"is the least Speed every normal beast of the species is Easy with, wherever it lies",
		function()
			for plot = 1, World.PlotCount do
				for _, biome in WorldLayout.biomes() do
					for _, band in Biomes[biome].Species do
						local need = TrainRules.needFor(haulFrom(plot, 0), band.species) :: number
						local rng = Random.new(plot)
						for _ = 1, 20 do
							local at = SpawnRules.drawIn(rng, biome, band.from, band.to)
							local mark = HaulRules.mark(
								haulFrom(plot, need),
								{ species = band.species, at = at }
							)
							expect({ plot, band.species, need, mark }).toEqual({
								plot,
								band.species,
								need,
								"reach",
							})
						end
					end
				end
			end
		end
	)

	it("is not one Speed more than it takes", function()
		local need = TrainRules.needFor(haulFrom(4, 0), "meadow_rare") :: number
		local strip, band = WorldLayout.biome("Meadow"), Biomes.Meadow.Species[3]
		local half = strip.width / 2 - Biomes.Meadow.EdgeMargin
		local isShort = false
		for _, x in { -half, half } do
			local at = { x = x, z = -(strip.start + band.to * strip.length) }
			local mark = HaulRules.mark(haulFrom(4, need - 1), { species = "meadow_rare", at = at })
			isShort = isShort or mark ~= "reach"
		end
		expect(need).toBeGreaterThan(100)
		expect(need).toBeLessThan(300)
		expect(isShort).toBe(true)
	end)
end)

describe("TrainRules.needFor and the player", function()
	it("asks for less with the cart out, as the mark does", function()
		local arms = TrainRules.needFor(haulFrom(4, 0), "swamp_epic") :: number
		local cart = TrainRules.needFor(haulFrom(4, 0, true), "swamp_epic") :: number
		expect(cart).toBeLessThan(arms)
	end)

	it("counts nothing they carry, since nobody trains with a beast", function()
		local loaded = table.clone(haulFrom(4, 0, true)) :: any
		loaded.riders = { { species = "swamp_rare", sleep = 40 } }
		local need = TrainRules.needFor(haulFrom(4, 0, true), "swamp_epic")
		expect(TrainRules.needFor(loaded, "swamp_epic")).toBe(need)
	end)
end)

describe("TrainRules.next", function()
	it("starts with the Snorehorn, the first a new player cannot bring home at ease", function()
		local goal = goalAt(0, MEADOW, 0)
		expect(goal.species).toBe("meadow_rare")
		expect(goal.need).toBe(TrainRules.needFor(haulFrom(4, 0), "meadow_rare"))
	end)

	it("goes on to the next one with the very Speed it asked for", function()
		local first = goalAt(0, MEADOW, 0)
		expect(goalAt(first.need - 1, MEADOW, 0).species).toBe("meadow_rare")
		expect(goalAt(first.need, MEADOW, 0).species).toBe("meadow_epic")
	end)

	it("is the Speed of the next rebirth once it is nearer than any beast", function()
		local epic = TrainRules.needFor(haulFrom(4, 0), "meadow_epic") :: number
		local goal = goalAt(epic, MEADOW, 0)
		expect(goal).toEqual({ species = nil, need = Rebirth.Steps[1].Speed })
	end)

	it("counts only the biomes the player has open", function()
		local goal = goalAt(300, { "Meadow", "Swamp" }, 1)
		expect(goal.species).toBe("swamp_common")
		expect(goalAt(300, MEADOW, 1).species).toBe("meadow_epic")
	end)

	it("never sends for a Legendary, which nobody can go and look for", function()
		for speed = 0, 60000, 500 do
			local goal = nextAt(speed, WorldLayout.biomes(), 10)
			local species = if goal then goal.species else nil
			expect(species ~= nil and string.find(species, "legendary") ~= nil).toBe(false)
		end
	end)

	it("is nothing once every beast is Easy and no rebirth is left", function()
		expect(nextAt(2000000, WorldLayout.biomes(), 10)).toBeNil()
	end)
end)
