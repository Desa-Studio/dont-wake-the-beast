--!strict
-- Tests for WeatherRules: when each stage has its weather, how strong it is and what it keeps clear of
-- (spec 007, W1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Giant = require(ReplicatedStorage.Shared.Config.Giant)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local Config = require(ReplicatedStorage.Shared.Config.Weather)
local World = require(ReplicatedStorage.Shared.Config.World)
local GiantRules = require(ReplicatedStorage.Shared.Rules.GiantRules)
local NightRules = require(ReplicatedStorage.Shared.Rules.NightRules)
local WeatherRules = require(ReplicatedStorage.Shared.Rules.WeatherRules)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- A real server time, 2026-12-24 at a whole five minutes, and two hours from it.
local START = 1798128000
local SPAN = 7200

type Spell = { stage: string, startsAt: number, endsAt: number }

-- Every weather of `stage` in SPAN, looked at each second.
local function spellsOf(stage: string): { Spell }
	local spells: { Spell } = {}
	for now = START, START + SPAN do
		local weather = WeatherRules.at(now, stage)
		local last = spells[#spells]
		if weather and (last == nil or last.startsAt ~= weather.startsAt) then
			table.insert(
				spells,
				{ stage = stage, startsAt = weather.startsAt, endsAt = weather.endsAt }
			)
		end
	end
	return spells
end

local function allSpells(): { Spell }
	local all: { Spell } = {}
	for _, stage in World.BiomeOrder do
		for _, spell in spellsOf(stage) do
			table.insert(all, spell)
		end
	end
	table.sort(all, function(one: Spell, other: Spell): boolean
		return one.startsAt < other.startsAt
	end)
	return all
end

describe("WeatherRules.at", function()
	it("gives each stage its own weather, for a minute, about every seven", function()
		for _, stage in World.BiomeOrder do
			local spells = spellsOf(stage)
			expect(#spells >= 12).toBe(true)
			for index, spell in spells do
				expect(spell.endsAt - spell.startsAt).toBe(60)
				if index > 1 then
					local gap = spell.startsAt - spells[index - 1].startsAt
					-- Longer only when the Giant took its turn.
					expect(gap >= 360 and gap <= 900).toBe(true)
				end
			end
			local weather = assert(WeatherRules.at(spells[1].startsAt + 30, stage))
			expect(weather.kind).toBe(Config.Kinds[stage])
		end
	end)

	it("comes in and goes out in four seconds, without a jump", function()
		local spell = spellsOf("Frost")[1]
		local function shareAt(second: number): number
			local weather = WeatherRules.at(spell.startsAt + second, "Frost")
			return if weather then weather.share else 0
		end
		expect(shareAt(-0.01)).toBe(0)
		expect(shareAt(0)).toBe(0)
		expect(shareAt(2)).toBeCloseTo(0.5, 5)
		expect(shareAt(4)).toBe(1)
		expect(shareAt(56)).toBe(1)
		expect(shareAt(58)).toBeCloseTo(0.5, 5)
		expect(shareAt(60)).toBe(0)
	end)
end)

describe("WeatherRules and what is around it", function()
	it("is never in two stages at once, nor in a neighbour right after", function()
		local all = allSpells()
		for index = 2, #all do
			local before, after = all[index - 1], all[index]
			expect(after.startsAt >= before.endsAt).toBe(true)
			if after.startsAt - before.endsAt < 10 then
				local one = table.find(World.BiomeOrder, before.stage) :: number
				local other = table.find(World.BiomeOrder, after.stage) :: number
				expect(math.abs(one - other) > 1).toBe(true)
			end
		end
	end)

	it("keeps clear of every night, from its warning to its dawn", function()
		for _, spell in allSpells() do
			for now = spell.startsAt, spell.endsAt - 1 do
				expect(NightRules.at(now).phase).toBe("Day")
			end
		end
	end)
end)

describe("WeatherRules and the Giant", function()
	it("keeps clear of the Giant, from when it stirs until all is over", function()
		local awake = 0
		for now = START, START + SPAN do
			if GiantRules.at(now).phase ~= "Asleep" then
				awake += 1
				expect((WeatherRules.stageAt(now))).toBeNil()
			end
		end
		expect(awake > 0).toBe(true)
	end)

	it("does not take the turn of the same stages each time", function()
		-- The stages that have their turn before the Giant wakes, in five of its nights.
		local spared: { [string]: boolean } = {}
		local every = Giant.EveryNights * Night.EverySeconds
		local first = math.ceil(START / every) * every
		for time = 0, 4 do
			local stage = WeatherRules.stageAt(first + time * every + Config.FirstSeconds)
			spared[assert(stage, "expected a weather before the Giant")] = true
		end
		for _, stage in World.BiomeOrder do
			expect({ stage, spared[stage] }).toEqual({ stage, true })
		end
	end)

	it("has no weather in a stage it does not know", function()
		for now = START, START + 600, 10 do
			expect(WeatherRules.at(now, "Plaza")).toBeNil()
		end
	end)
end)
