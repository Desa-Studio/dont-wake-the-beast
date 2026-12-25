--!strict
-- Tests for the pace of Frost and Volcano (task R003-T040, decision D52 of spec 003): when an active
-- player opens each one, and that what sleeps there is worth the longer way to whoever has just paid
-- for it. The trips are those of ProgressSim's player, played by HaulSim with every hazard of the map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulTrips = require(ReplicatedStorage.Tests.balance.HaulTrips)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Each new stage, the one before it and the rebirth the player has done when it opens it.
type Stage = { read name: string, read before: string, read after: number }
local STAGES: { Stage } = {
	{ name = "Frost", before = "Canyon", after = 5 },
	{ name = "Volcano", before = "Frost", after = 7 },
}
-- The players: five seeds in the middle of the row and one at each end of it.
type Game = { read seed: number, read plot: number }
local GAMES: { Game } = {
	{ seed = 1, plot = 4 },
	{ seed = 2, plot = 4 },
	{ seed = 3, plot = 4 },
	{ seed = 4, plot = 4 },
	{ seed = 5, plot = 4 },
	{ seed = 48, plot = 1 },
	{ seed = 41, plot = 8 },
}
-- Past the eighth rebirth.
local SECONDS = 27000
-- The least share of full carts that gets home, as in Hauls.spec.
local SAFE_SHARE = 0.75

-- How many rebirths of `run` came before `at`.
local function rebirthsBefore(run: ProgressSim.Run, at: number): number
	local count = 0
	for _, moment in ProgressSim.rebirthsAt(run.events) do
		count += if moment < at then 1 else 0
	end
	return count
end

describe("Frost and Volcano", function()
	it("open after the fifth rebirth and after the seventh, each before the next one", function()
		for _, game in GAMES do
			local run = ProgressSim.run({
				seed = game.seed,
				plot = game.plot,
				seconds = SECONDS,
				trainPerTrip = 30,
			})
			for _, stage in STAGES do
				local at = run.biomeAt[stage.name] or math.huge
				expect({ game.seed, stage.name, rebirthsBefore(run, at) }).toEqual({
					game.seed,
					stage.name,
					stage.after,
				})
			end
		end
	end)
end)

describe("The first trips to Frost and Volcano", function()
	it("bring a full cart home", function()
		for _, stage in STAGES do
			local trips = HaulTrips.first(stage.name)
			expect(#trips).toBeGreaterThan(0)
			for _, outing in trips do
				local arrived = HaulTrips.play(outing, HaulTrips.full(outing, stage.name)).arrived
				expect({ stage.name, outing.speed, arrived, arrived >= SAFE_SHARE }).toEqual({
					stage.name,
					outing.speed,
					arrived,
					true,
				})
			end
		end
	end)

	it("pay more for their time than the stage before or a single beast", function()
		for _, stage in STAGES do
			for _, outing in HaulTrips.first(stage.name) do
				local function worth(biome: string, count: number): number
					local wish = { biome = biome, count = count, rarest = "Epic" :: "Epic" }
					return HaulTrips.play(outing, wish).worth
				end
				local new = worth(stage.name, outing.slots)
				local before, one = worth(stage.before, outing.slots), worth(stage.name, 1)
				expect({ stage.name, outing.speed, new, new > before, new > one }).toEqual({
					stage.name,
					outing.speed,
					new,
					true,
					true,
				})
			end
		end
	end)
end)

describe("The species of each stage", function()
	local LIGHT = "volcano_common"

	-- The Common of Volcano is light, so that it gives something at once; the others are for later, one by one
	-- (spec 011, AE).
	it(
		"weigh and give more than the Epic of the stage before, but for the weight of one",
		function()
			local heaviest, richest = 0, 0
			for _, biome in WorldLayout.biomes() do
				local weight, coins = heaviest, richest
				for _, species in BeastRegistry.inBiome(biome) do
					local isHeavier = species.weight > weight or species.id == LIGHT
					local isMore = isHeavier and species.coinsPerSecond > coins
					expect({ species.id, isMore }).toEqual({ species.id, true })
					if species.rarity == "Epic" then
						heaviest, richest = species.weight, species.coinsPerSecond
					end
				end
			end
		end
	)
end)
