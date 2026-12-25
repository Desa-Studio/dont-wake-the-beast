--!strict
-- Tests for ValidateHelp: the numbers of helping another player, and of a beast taken up from the ground, fit
-- together before the server starts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Help = require(ReplicatedStorage.Shared.Config.Help)
local Trip = require(ReplicatedStorage.Shared.Config.Trip)
local ValidateHelp = require(ReplicatedStorage.Shared.Config.ValidateHelp)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- `config` with `name` changed. Reason: a broken config holds any type.
local function with(config: any, name: string, value: unknown): any
	local copy = table.clone(config)
	copy[name] = value
	return copy
end

describe("ValidateHelp.all", function()
	it("finds nothing wrong with the numbers of the game", function()
		expect(ValidateHelp.all(Help, Trip)).toEqual({})
	end)

	it("names what is not a number above 0", function()
		expect(ValidateHelp.all(with(Help, "RewardSeconds", 0), Trip)).toEqual({
			"help: RewardSeconds is not a number above 0",
		})
		expect(ValidateHelp.all(with(Help, "WindowSeconds", "ten"), Trip)).toEqual({
			"help: WindowSeconds is not a number above 0",
		})
	end)

	it("asks that who is helped stays in sight", function()
		expect(ValidateHelp.all(with(Help, "SeeStuds", Help.KeepStuds - 1), Trip)).toEqual({
			"help: SeeStuds is less than KeepStuds",
		})
	end)

	it("asks that a help goes on for longer than the delay it is asked for with", function()
		expect(ValidateHelp.all(with(Help, "KeepSeconds", Trip.LagSeconds / 2), Trip)).toEqual({
			"help: KeepSeconds is less than LagSeconds",
		})
	end)

	it("asks that a help may go on from where it may begin", function()
		expect(ValidateHelp.all(with(Help, "KeepStuds", Trip.CalmDistance - 1), Trip)).toEqual({
			"help: KeepStuds is less than CalmDistance of the trip",
		})
	end)

	it("asks that the least sleep of a loose beast is no more than the most", function()
		expect(ValidateHelp.all(Help, with(Trip, "LooseSleepLeast", Trip.LooseSleep + 1))).toEqual({
			"trip: LooseSleepLeast is more than LooseSleep",
		})
	end)
end)
