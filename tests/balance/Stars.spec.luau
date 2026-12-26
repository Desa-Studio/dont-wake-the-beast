--!strict
-- Tests for what the falling star gives (spec 007, J4): the player who gets the beast of every star, always
-- of the species that pays the most, does its first two rebirths a little sooner and inside their windows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)
local SimState = require(ReplicatedStorage.Tests.balance.SimState)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The windows of the first two rebirths (R001-T056), and the most a star may take off them on average.
local WINDOWS: { { number } } = { { 720, 1080 }, { 2100, 2700 } }
local MOST_SHARE = 0.05
-- Twenty players: one run gives anything from 3 % later to 10 % sooner, by the beasts it happens to roll,
-- so that six on one plot said 5.6 % of what is 3.5 % (spec 007, J4: the star and the 5 %).
local SEEDS = 10
local PLOTS: { number } = { 1, 4 }

local STARS: SimState.World = table.clone(ProgressSim.FULL) :: any
(STARS :: any).stars = true

type Player = { read label: string, read with: { number }, read without: { number } }

local function rebirths(seed: number, plot: number, world: SimState.World?): { number }
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = 3000,
		trainPerTrip = 30,
		world = world,
	}).events)
end

describe("ProgressSim with every star", function()
	local players: { Player } = {}
	for seed = 1, SEEDS do
		for _, plot in PLOTS do
			table.insert(players, {
				label = `seed {seed} plot {plot}`,
				with = rebirths(seed, plot, STARS),
				without = rebirths(seed, plot),
			})
		end
	end

	it("takes no rebirth out of its window", function()
		local out = {}
		for _, player in players do
			for index, window in WINDOWS do
				local at, before = player.with[index], player.without[index]
				-- One that is out of it without any star is not the star's doing.
				if at < math.min(window[1], before) or at > math.max(window[2], before) then
					table.insert(
						out,
						string.format("%s #%d: %d -> %d", player.label, index, before, at)
					)
				end
			end
		end
		expect(table.concat(out, ", ")).toBe("")
	end)

	it("brings them forward by a twentieth at most", function()
		for index in WINDOWS do
			local saved = 0
			for _, player in players do
				saved += (1 - player.with[index] / player.without[index]) / #players
			end
			expect({ index, saved, saved <= MOST_SHARE }).toEqual({ index, saved, true })
		end
	end)

	it("does change something: the star is in the run", function()
		local changed = 0
		for _, player in players do
			-- The second one: the first star after the tutorial comes when some have just had their first.
			changed += if player.with[2] ~= player.without[2] then 1 else 0
		end
		-- Not in all: up to the first rebirth the goals send the player for beasts that no star falls on.
		expect(changed >= #players / 3).toBe(true)
	end)
end)
