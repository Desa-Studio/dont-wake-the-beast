--!strict
-- The trips of the line of goals up to the first rebirth (spec 015), with a player who does what it says and nothing
-- more: ProgressSim's own is reborn before most of them, so no other spec sees what they give.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ProgressSim = require(script.Parent.ProgressSim)

local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local SEEDS, PLOTS = 5, { 1, 4 }
-- The seconds of the first rebirth, on average, and of the second, in every game.
local FIRST_REBIRTH: { number } = { 720, 1000 }
local SECOND_REBIRTH: { number } = { 2100, 2700 }
-- The most seconds without a beast coming home, once the tutorial is over.
local LONGEST_WAIT = 75
-- The most coins per second of the pen that rebirths first: a beast that gives more than these would show here, and
-- not in the seconds, as this player waits for the Speed with coins to spare.
local MOST_RATE = 600
-- The most coins the first rebirth takes: goals that pay too much would show here and nowhere else.
local MOST_COINS = 400000

local world = table.clone(ProgressSim.FULL) :: any
world.obeys = true

type Game = {
	read id: string,
	read events: { ProgressSim.Event },
	read rebirths: { number },
	read rate: number,
	read purse: number,
}

local games: { Game } = {}
for seed = 1, SEEDS do
	for _, plot in PLOTS do
		local options =
			{ seed = seed, plot = plot, seconds = 3000, trainPerTrip = 30, world = world }
		local run = ProgressSim.run(options)
		table.insert(games, {
			id = `seed {seed}, plot {plot}`,
			events = run.events,
			rebirths = ProgressSim.rebirthsAt(run.events),
			rate = run.rates[1],
			purse = run.purses[1],
		})
	end
end

describe("Who does what the line of goals says", function()
	it("collects every trip and every stretch before the first rebirth", function()
		for _, game in games do
			local had: { [string]: boolean } = {}
			for _, event in game.events do
				if event.kind == "goal" and event.at <= game.rebirths[1] then
					had[event.detail] = true
				end
			end
			local missed = {}
			for _, goal in Goals.Big do
				local isBefore = goal.After ~= nil and goal.After <= 6
				if isBefore and not had[goal.Id] then
					table.insert(missed, goal.Id)
				end
			end
			expect({ game.id, missed }).toEqual({ game.id, {} })
		end
	end)
end)

describe("The pace of who does what the line of goals says", function()
	it("is reborn when anybody else is", function()
		local sum = 0
		for _, game in games do
			local second = game.rebirths[2] or math.huge
			local isIn = second >= SECOND_REBIRTH[1] and second <= SECOND_REBIRTH[2]
			expect({ game.id, second, isIn }).toEqual({ game.id, second, true })
			sum += game.rebirths[1]
		end
		local first = sum / #games
		expect(first).toBeGreaterThanOrEqual(FIRST_REBIRTH[1])
		expect(first).toBeLessThanOrEqual(FIRST_REBIRTH[2])
	end)

	it("never goes long without bringing one home", function()
		for _, game in games do
			local last: number?, longest = nil, 0
			for _, event in game.events do
				if event.at > game.rebirths[1] then
					break
				elseif event.kind == "goal" and event.detail == "beasts5" then
					last = event.at
				elseif event.kind == "delivered" and last then
					longest = math.max(longest, event.at - last)
					last = event.at
				end
			end
			expect({ game.id, longest, longest > 0 and longest <= LONGEST_WAIT }).toEqual({
				game.id,
				longest,
				true,
			})
		end
	end)
end)

describe("What who does what the line of goals says earns", function()
	it("is not given a beast that pays too much", function()
		for _, game in games do
			expect({ game.id, game.rate, game.rate <= MOST_RATE }).toEqual({
				game.id,
				game.rate,
				true,
			})
		end
	end)

	it("is not paid too much by the goals", function()
		for _, game in games do
			expect({ game.id, game.purse, game.purse <= MOST_COINS }).toEqual({
				game.id,
				game.purse,
				true,
			})
		end
	end)
end)
