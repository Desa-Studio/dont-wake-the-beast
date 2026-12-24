--!strict
-- Tests for the pace of who uses every gift code there may be (spec 007, I1): all that Config/Codes lets
-- them pay together, as soon as each rebirth starts, brings no rebirth forward by more than 5 %. Bringing
-- a friend gives neither coins nor Speed, so it is not here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local CodeRules = require(ReplicatedStorage.Shared.Rules.CodeRules)
local ProgressSim = require(ReplicatedStorage.Tests.balance.ProgressSim)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local MOST = 0.05
local FIRST_REBIRTH: { number } = { 720, 1080 }
local SECOND_REBIRTH: { number } = { 2100, 2700 }

-- Every code of a moment as one: together they pay MaxShare at most.
local function gift(rebirths: number): number
	local all = { share = Codes.MaxShare, chances = 0, startsAt = 0, endsAt = 1 }
	return CodeRules.giftOf(all, rebirths).coins
end

-- When the player of `seed` on `plot` did the first two rebirths, with the gifts or without them.
local function rebirths(seed: number, plot: number, hasGifts: boolean): { number }
	return ProgressSim.rebirthsAt(ProgressSim.run({
		seed = seed,
		plot = plot,
		seconds = 3000,
		trainPerTrip = 30,
		gift = if hasGifts then gift else nil,
	}).events)
end

describe("A player who uses every gift code", function()
	it("does the first two rebirths in their windows and 5 % sooner at most", function()
		for seed = 1, 3 do
			for _, plot in { 1, 4 } do
				local with, without = rebirths(seed, plot, true), rebirths(seed, plot, false)
				for index, window in { FIRST_REBIRTH, SECOND_REBIRTH } do
					local label = `seed {seed} plot {plot}: {without[index]} -> {with[index]}`
					expect({ label, with[index] >= without[index] * (1 - MOST) }).toEqual({
						label,
						true,
					})
					if seed == 1 and plot == 4 then
						local isIn = with[index] >= window[1] and with[index] <= window[2]
						expect({ label, isIn }).toEqual({ label, true })
					end
				end
			end
		end
	end)
end)
