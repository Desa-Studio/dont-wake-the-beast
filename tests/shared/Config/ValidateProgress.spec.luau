--!strict
-- Tests for ValidateProgress: the checks of the treadmill and the rebirths before the server starts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local ValidateProgress = require(ReplicatedStorage.Shared.Config.ValidateProgress)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- Reason: the copies are plain tables that a test breaks on purpose, as a broken Config would.
type Loose = { [any]: any }

-- Returns a copy of `config` that shares no table with it, so a test can change it.
local function copy(config: Loose): Loose
	local out = {}
	for key, value in config do
		out[key] = if type(value) == "table" then copy(value) else value
	end
	return out
end

-- Returns a copy of the game's treadmill that a test can break.
local function treadmill(): Loose
	-- Reason: the frozen config is read as plain tables to copy it.
	return copy(Treadmill :: any)
end

-- Returns a copy of the game's rebirths that a test can break.
local function rebirth(): Loose
	-- Reason: the frozen config is read as plain tables to copy it.
	return copy(Rebirth :: any)
end

describe("ValidateProgress.treadmill", function()
	it("passes the game's own Treadmill and Rebirth", function()
		expect(ValidateProgress.treadmill(Treadmill)).toEqual({})
		expect(ValidateProgress.rebirth(Rebirth, Treadmill)).toEqual({})
		expect(ValidateProgress.all()).toEqual({})
	end)

	it("refuses a level that gains no more than the one before", function()
		local broken = treadmill()
		broken.Levels[3].SpeedPerSecond = 8

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateProgress.treadmill(broken :: any)

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("level 2")
		expect(problems[1]).toMatch("SpeedPerSecond")
	end)

	it("refuses a ladder other than 1, 2, 4, 8 and 16", function()
		local broken = treadmill()
		broken.Ladder = { 1, 2, 4, 8 }

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateProgress.treadmill(broken :: any)

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("Ladder")
	end)
end)

describe("ValidateProgress.rebirth", function()
	it("refuses rebirth requirements that do not grow", function()
		local broken = rebirth()
		broken.Steps[3].Coins = 150000

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateProgress.rebirth(broken :: any, Treadmill)

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("rebirth 3")
		expect(problems[1]).toMatch("Coins")
	end)

	it("refuses a cart on an odd rebirth", function()
		local broken = rebirth()
		broken.Steps[1].Cart = true

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateProgress.rebirth(broken :: any, Treadmill)

		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("rebirth 1")
		expect(problems[1]).toMatch("cart")
	end)

	it("refuses a treadmill without one level per rebirth plus level 0", function()
		local short = treadmill()
		table.remove(short.Levels)

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateProgress.rebirth(Rebirth, short :: any)

		-- One level short: as many levels as rebirths, without level 0's.
		expect(#short.Levels).toBe(#Rebirth.Steps)
		expect(#problems).toBe(1)
		expect(problems[1]).toMatch("level")
	end)
end)
