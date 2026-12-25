--!strict
-- Tests for ValidateProgress: the checks of the treadmill and the rebirths before the server starts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Persistence = require(ReplicatedStorage.Shared.Config.Persistence)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local TreadmillLooks = require(ReplicatedStorage.Shared.Config.TreadmillLooks)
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

	it("refuses a ladder other than the one that doubles from 1 to 256", function()
		local ladders = {
			{ 1, 2, 4, 8, 16 },
			{ 1, 2, 4, 8, 16, 32, 64, 128, 255 },
			{ 1, 2, 4, 8, 16, 32, 64, 128, 256, 512 },
		}
		for _, ladder in ladders do
			local broken = treadmill()
			broken.Ladder = ladder

			-- Reason: the broken copy stands in for the config type on purpose.
			local problems = ValidateProgress.treadmill(broken :: any)

			expect(#problems).toBe(1)
			expect(problems[1]).toMatch("Ladder")
			expect(problems[1]).toMatch("256")
		end
	end)
end)

describe("ValidateProgress.treadmill bubbles", function()
	-- Bubbles that are fine but for what `wrong` says.
	local function but(wrong: { [string]: number }): { [string]: number }
		local bubbles = { Every = 7, Seconds = 5, Share = 0.1, GoldenEvery = 5, GoldenShare = 0.3 }
		for field, value in wrong do
			bubbles[field] = value
		end
		return bubbles
	end

	it("refuses bubbles that never end, that give nothing or that give more than 15 %", function()
		local wrong = {
			but({ Seconds = 7 }),
			but({ Every = 0, Seconds = 0 }),
			but({ Share = 0.12 }),
			but({ GoldenShare = 0.36 }),
			but({ Every = 1, Seconds = 0.5 }),
			but({ GoldenEvery = 0 }),
			but({ GoldenEvery = 2.5 }),
			but({ GoldenShare = 0.1 }),
			-- Sooner than the plain ones make room for it: who got off right after would gain more.
			but({ Share = 0.11, GoldenEvery = 3, GoldenShare = 0.31 }),
		}
		for _, bubbles in wrong do
			local broken = treadmill()
			broken.Bubbles = bubbles
			-- Reason: the broken copy stands in for the config type on purpose.
			local problems = ValidateProgress.treadmill(broken :: any)
			expect(#problems).toBe(1)
			expect(problems[1]).toMatch("Bubbles")
		end
	end)
end)

describe("ValidateProgress.treadmillLooks", function()
	it("passes the game's own treadmill looks", function()
		expect(#TreadmillLooks.Levels).toBe(11)
		expect(ValidateProgress.treadmillLooks(TreadmillLooks)).toEqual({})
		expect(ValidateProgress.all()).toEqual({})
	end)

	it("refuses looks that are not one per level from 0 to 10", function()
		-- Reason: the frozen config is read as plain tables to copy it.
		local short = copy(TreadmillLooks :: any)
		table.remove(short.Levels)
		local long = copy(TreadmillLooks :: any)
		table.insert(long.Levels, copy(long.Levels[1]))

		-- Reason: the broken copies stand in for the config type on purpose.
		local shortProblems = ValidateProgress.treadmillLooks(short :: any)
		local longProblems = ValidateProgress.treadmillLooks(long :: any)

		expect(#shortProblems).toBe(1)
		expect(shortProblems[1]).toMatch("11 levels")
		expect(#longProblems).toBe(1)
		expect(longProblems[1]).toMatch("11 levels")
	end)

	it("refuses stripes, rails and a belt out of range", function()
		-- Reason: the frozen config is read as plain tables to copy it.
		local broken = copy(TreadmillLooks :: any)
		broken.Levels[2].Stripes = 1.5
		broken.Levels[3].Stripes = 7
		broken.Levels[4].RailHeight = 0
		broken.Levels[5].RailHeight = 5.5
		broken.BeltSpeed = 0

		-- Reason: the broken copy stands in for the config type on purpose.
		local problems = ValidateProgress.treadmillLooks(broken :: any)

		expect(#problems).toBe(5)
		expect(problems[1]).toMatch("level 1: Stripes")
		expect(problems[2]).toMatch("level 2: Stripes")
		expect(problems[3]).toMatch("level 3: RailHeight")
		expect(problems[4]).toMatch("level 4: RailHeight")
		expect(problems[5]).toMatch("BeltSpeed")
	end)
end)

describe("ValidateProgress.persistence", function()
	it("passes the game's own save gap", function()
		expect(ValidateProgress.persistence(Persistence)).toEqual({})
	end)

	it("rejects a save gap of 0", function()
		-- Reason: the list holds what a broken Config would hand, a missing value included.
		local gaps: { any } = { 0, -6, 0 / 0, math.huge, "6" }
		for _, gap in gaps do
			-- Reason: the frozen config is read as plain tables to copy it.
			local broken = copy(Persistence :: any)
			broken.SaveGapSeconds = gap

			-- Reason: the broken copy stands in for the config type on purpose.
			local problems = ValidateProgress.persistence(broken :: any)

			expect(#problems).toBe(1)
			expect(problems[1]).toMatch("SaveGapSeconds")
		end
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
