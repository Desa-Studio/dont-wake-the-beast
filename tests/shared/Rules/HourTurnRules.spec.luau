--!strict
-- Tests for HourTurnRules: which sleeping beasts turn into mutated ones as a Golden Hour begins, so that what the
-- banner says is so from its first minute (spec 012, AS).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Night = require(ReplicatedStorage.Shared.Config.Night)
local HourTurnRules = require(ReplicatedStorage.Shared.Rules.HourTurnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Beast = require(ReplicatedStorage.Shared.Types.Beast)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local function anyone(): boolean
	return true
end

-- `count` normal beasts of Meadow that sleep.
local function meadow(count: number): { Beast.Record }
	local records: { Beast.Record } = {}
	for index = 1, count do
		local record: Beast.Record = {
			id = `meadow-{index}`,
			species = "meadow_common",
			state = "Sleeping",
			position = Vector3.new(index, 1, -100),
		}
		table.insert(records, record)
	end
	return records
end

-- Turns beasts of Meadow until none is due, and returns how many.
local function turnAll(records: { Beast.Record }): number
	for count = 0, #records do
		local record = HourTurnRules.next(records, "Meadow", 0.5, anyone)
		if record == nil then
			return count
		end
		record.mutation = "Golden"
	end
	error("never had enough")
end

describe("HourTurnRules.next", function()
	it("turns one of every three, and no more", function()
		expect(turnAll(meadow(11))).toBe(4)
		expect(turnAll(meadow(3))).toBe(1)
		expect(turnAll({})).toBe(0)
	end)

	it("counts those that have a mutation already", function()
		local records = meadow(11)
		records[1].mutation, records[2].mutation, records[3].mutation =
			"Golden", "Crystal", "Shadow"
		expect(turnAll(records)).toBe(1)
	end)

	it("takes any of the biome, as the roll says, and none of another", function()
		local records = meadow(11)
		local seen: { [string]: boolean } = {}
		local count = 0
		for index = 0, 10 do
			local record = HourTurnRules.next(records, "Meadow", (index + 0.5) / 11, anyone)
			seen[assert(record, "expected a beast").id] = true
		end
		for _ in seen do
			count += 1
		end
		expect(count).toBe(11)
		expect(HourTurnRules.next(records, "Meadow", 1, anyone)).never.toBeNil()
		expect(HourTurnRules.next(records, "Swamp", 0.5, anyone)).toBeNil()
	end)
end)

describe("HourTurnRules.next and the beasts that are not for it", function()
	it("leaves those the caller says", function()
		local records = meadow(2)
		local record = HourTurnRules.next(records, "Meadow", 0, function(one: Beast.Record): boolean
			return one.id ~= "meadow-1"
		end)
		expect(assert(record, "expected the other one").id).toBe("meadow-2")
	end)

	it(
		"leaves a Legendary, a stray, the first one of a new player and what does not sleep",
		function()
			local records = meadow(4)
			records[1].species = "meadow_legendary"
			records[2].species, records[2].stray = "swamp_common", "Meadow"
			records[3].laidFor = 1
			records[4].state = "Carried"
			for _, biome in { "Meadow", "Swamp" } do
				expect(HourTurnRules.next(records, biome, 0.5, anyone)).toBeNil()
			end
		end
	)
end)

describe("HourTurnRules.mutationFor", function()
	it("gives each mutation as often as it is born, and always one", function()
		local counts: { [string]: number } = { Golden = 0, Crystal = 0, Shadow = 0 }
		for index = 0, 6200 do
			local mutation = HourTurnRules.mutationFor(index / 6200)
			counts[mutation] += 1
		end
		expect(math.abs(counts.Shadow - 200) <= 2).toBe(true)
		expect(math.abs(counts.Crystal - 1000) <= 2).toBe(true)
		expect(math.abs(counts.Golden - 5000) <= 2).toBe(true)
	end)
end)

describe("HourTurnRules.nextMoonlit", function()
	-- Turns beasts of Meadow until none is due, and returns how many.
	local function turnGolden(records: { Beast.Record }, moonlit: { [string]: string }): number
		for count = 0, #records do
			local record = HourTurnRules.nextMoonlit(records, "Meadow", 0.5, anyone, moonlit)
			if record == nil then
				return count
			end
			record.mutation, moonlit[record.id] = "Golden", "Meadow"
		end
		error("never had enough")
	end

	it("turns the number of its biome, however many have a mutation of their own", function()
		local records = meadow(11)
		records[1].mutation, records[2].mutation = "Golden", "Crystal"
		expect(turnGolden(records, {})).toBe(Night.MoonTurns[1])
	end)

	it("counts those the moon turned, also once somebody took one", function()
		local records = meadow(11)
		local moonlit: { [string]: string } = { ["swamp-1"] = "Swamp" }
		expect(turnGolden(records, moonlit)).toBe(Night.MoonTurns[1])
		for _, record in records do
			record.state = if record.mutation then "Carried" else record.state
		end
		expect(turnGolden(records, moonlit)).toBe(0)
	end)

	it("turns fewer the farther the biome is", function()
		local before = math.huge
		for _, count in Night.MoonTurns do
			expect(count >= 1 and count <= before).toBe(true)
			before = count
		end
		expect(#Night.MoonTurns).toBe(#WorldLayout.biomes())
	end)
end)
