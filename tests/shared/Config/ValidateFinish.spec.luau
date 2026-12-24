--!strict
-- Tests for ValidateFinish: the checks of the sizes, the rewards of the collection, the numbers of the
-- effects and the leaderboard before the server starts (decisions D95, D96, D98 and D140).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local Collection = require(ReplicatedStorage.Shared.Config.Collection)
local Effects = require(ReplicatedStorage.Shared.Config.Effects)
local Leaderboard = require(ReplicatedStorage.Shared.Config.Leaderboard)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)
local ValidateFinish = require(ReplicatedStorage.Shared.Config.ValidateFinish)
local ValidateProgress = require(ReplicatedStorage.Shared.Config.ValidateProgress)
local World = require(ReplicatedStorage.Shared.Config.World)

local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Config = ReplicatedStorage.Shared.Config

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

-- The one problem of `problems`; fails the test when there is not exactly one.
local function only(problems: { string }): string
	assert(#problems == 1, `expected one problem, got: {table.concat(problems, "; ")}`)
	return problems[1]
end

-- The one problem of the game's own sizes, rewards or effects once `change` broke a copy of them.
-- Reason: each frozen config is read as plain tables to copy it, and the broken copy stands in for
-- the config type on purpose.
local function sizesProblem(change: (sizes: Loose) -> ()): string
	local broken = copy(Sizes :: any)
	change(broken)
	return only(ValidateFinish.sizes(broken :: any))
end

local function collectionProblem(change: (rewards: Loose) -> ()): string
	local broken = copy(Collection :: any)
	change(broken.Rewards)
	return only(ValidateFinish.collection(broken :: any, World.BiomeOrder, BiomePrices))
end

local function effectsProblem(change: (effects: Loose) -> ()): string
	local broken = copy(Effects :: any)
	change(broken)
	return only(ValidateFinish.effects(broken :: any))
end

describe("ValidateFinish.all", function()
	afterEach(function()
		jest.unmock(Config.Sizes)
		jest.resetModules()
	end)

	it("accepts the game's own config", function()
		expect(ValidateFinish.all()).toEqual({})
		expect(ValidateProgress.all()).toEqual({})
	end)

	it("reaches the checks the server runs at its start", function()
		-- Reason: the broken copy stands in for the frozen config on purpose.
		local broken = copy(Sizes :: any)
		broken.Large.Coins = 0.5
		jest.resetModules()
		jest.mock(Config.Sizes, function()
			return broken
		end)
		local fresh = require(Config.ValidateProgress) :: typeof(ValidateProgress)

		expect(only(fresh.all())).toMatch("Large")
	end)
end)

describe("ValidateFinish.sizes", function()
	it("names sizes whose chances add up to 1", function()
		expect(sizesProblem(function(sizes)
			sizes.Small.Chance = 0.9
		end)).toMatch("Chance")
	end)

	it("names a large beast that pays less", function()
		for _, field in { "Coins", "Weight" } do
			local problem = sizesProblem(function(sizes)
				sizes.Large[field] = 1
			end)
			expect(problem).toMatch("Large")
			expect(problem).toMatch(field)
		end
	end)

	it("names a number that is missing or not above 0", function()
		for _, field in { "Chance", "Weight", "Coins" } do
			for _, value in { 0, -1, 0 / 0, math.huge, "x" } :: { any } do
				local problem = sizesProblem(function(sizes)
					sizes.Small[field] = value
				end)
				expect(problem).toMatch("Small")
				expect(problem).toMatch(field)
			end
		end
	end)

	it("names a size without a row and a row of no size", function()
		expect(sizesProblem(function(sizes)
			sizes.Large = nil
		end)).toMatch("Large")
		expect(sizesProblem(function(sizes)
			sizes.Huge = copy(sizes.Large)
		end)).toMatch("Huge")
	end)
end)

describe("ValidateFinish.collection", function()
	it("names a biome without a reward", function()
		expect(collectionProblem(function(rewards)
			rewards.Canyon = nil
		end)).toMatch("Canyon")
	end)

	it("names a reward that is not a whole number above 0", function()
		for _, value in { 0, -5, 10.5, 0 / 0, math.huge, "x" } :: { any } do
			expect(collectionProblem(function(rewards)
				rewards.Meadow = value
			end)).toMatch("Meadow")
		end
	end)

	it("names a reward that is not above the one before", function()
		expect(collectionProblem(function(rewards)
			rewards.Swamp = rewards.Meadow
		end)).toMatch("Swamp")
	end)

	it("names a reward that pays for the next biome", function()
		local problem = collectionProblem(function(rewards)
			rewards.Swamp = BiomePrices.Canyon
			rewards.Canyon = BiomePrices.Canyon + 1
		end)
		expect(problem).toMatch("Swamp")
		expect(problem).toMatch("Canyon")
	end)

	it("names a reward of a biome no profile has", function()
		expect(collectionProblem(function(rewards)
			rewards.Atlantis = 5
		end)).toMatch("Atlantis")
	end)
end)

describe("ValidateFinish.effects", function()
	it("names a hitch that is not longer than a slow frame", function()
		expect(effectsProblem(function(effects)
			effects.HitchSeconds = effects.SlowFrameSeconds
		end)).toMatch("HitchSeconds")
	end)

	it("names a number that is missing", function()
		for _, field in { "SlowFrameSeconds", "AverageSeconds", "SlowSeconds", "WarmupSeconds" } do
			expect(effectsProblem(function(effects)
				effects[field] = nil
			end)).toMatch(field)
		end
	end)

	it("names a Speed mark that is not above the one before", function()
		expect(effectsProblem(function(effects)
			effects.SpeedMarks[3] = effects.SpeedMarks[2]
		end)).toMatch("SpeedMarks")
	end)
end)

-- The one problem of the game's own leaderboard once `field` holds `value`.
local function leaderboardProblem(field: string, value: unknown): string
	-- Reason: the copy stands in for the config type, broken on purpose.
	local broken = copy(Leaderboard :: any)
	broken[field] = value
	return only(ValidateFinish.leaderboard(broken :: any))
end

describe("ValidateFinish.leaderboard", function()
	it("accepts the one of the game", function()
		expect(ValidateFinish.leaderboard(Leaderboard)).toEqual({})
	end)

	it("names a time that is not above 0", function()
		for _, field in { "SaveSeconds", "ShowSeconds", "AnswerSeconds" } do
			for _, value in { 0, 0 / 0, math.huge, "x" } :: { any } do
				expect(leaderboardProblem(field, value)).toMatch(field)
			end
		end
	end)

	it("names a highest score that is not whole or that Luau cannot count to", function()
		for _, value in { 10.5, 2 ^ 54, 0 } do
			expect(leaderboardProblem("MaxScore", value)).toMatch("MaxScore")
		end
	end)

	it("names a store without a name or with one Roblox does not take", function()
		for _, value in { "", string.rep("a", 51), 5 } :: { any } do
			expect(leaderboardProblem("StoreName", value)).toMatch("StoreName")
		end
	end)

	it("names a key that does not carry the UserId", function()
		for _, value in { "Player", "%s", "%d%d", 5 } :: { any } do
			expect(leaderboardProblem("KeyFormat", value)).toMatch("KeyFormat")
		end
	end)
end)
