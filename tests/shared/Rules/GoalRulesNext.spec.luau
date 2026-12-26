--!strict
-- Tests for GoalRules past the list (spec 009): what a player is asked for or paid once Canyon is next, so
-- that there is always something to do, and which claims are theirs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local TreadmillRules = require(ReplicatedStorage.Shared.Rules.TreadmillRules)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Fields = { [string]: unknown }

local LISTED = #Goals.List
local ALL_BIOMES = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" }

-- Reason: the fields a case changes are merged by name.
local function with(base: Fields, fields: Fields?): any
	for field, value in fields or {} do
		base[field] = value
	end
	return base
end

-- A player with Canyon open, three rebirths and a pen with room, and `fields` over it.
local function facts(fields: Fields?): Goal.Facts
	return with({
		beasts = 5,
		speed = 0,
		rebirths = 3,
		upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		biomes = { "Meadow", "Swamp", "Canyon" },
		collection = { meadow_common = { Normal = true } },
		coins = 0,
		penSpace = 10,
		giant = false,
		helped = false,
		within = { "Canyon" },
	}, fields)
end

local function tally(fields: Fields?): Goal.Tally
	return with({ big = {}, giant = false, errands = 0, count = 0 }, fields)
end

-- Every big goal but those of `left`.
local function allBut(left: { string }): { [string]: boolean }
	local big = {}
	for _, goal in Goals.Big do
		if not table.find(left, goal.Id) then
			big[goal.Id] = true
		end
	end
	return big
end

-- What the line says, as "<Id>" or "<Id> met".
local function nextId(done: number, of: Goal.Tally, player: Goal.Facts): string
	local step = GoalRules.next(done, of, player)
	return if step.isMet then `{step.goal.Id} met` else step.goal.Id
end

local function numberOf(id: string): number
	local number = 0
	for _, goals in { Goals.List, Goals.Big, Goals.Errands } do
		for _, goal in goals do
			number += 1
			if goal.Id == id then
				return number
			end
		end
	end
	error(`no goal "{id}"`)
end

describe("GoalRules.next in the list", function()
	it("asks for each goal in order, and for nothing else before Canyon", function()
		for done = 0, Goals.ErrandsFrom - 1 do
			local new = facts({ rebirths = 0, beasts = 0, biomes = { "Meadow" }, collection = {} })
			local step = GoalRules.next(done, tally({ big = tripsDone().big, count = 99 }), new)
			expect({ step.number, step.isMet }).toEqual({ done + 1, false })
			expect(step.goal).toBe(Goals.List[done + 1])
		end
	end)

	it(
		"gives errands while the coins of Canyon are far, and asks for it when they are near",
		function()
			local far = facts({ rebirths = 2, biomes = { "Meadow", "Swamp" }, coins = 500000 })
			expect(nextId(12, tally(), far)).toBe("home5")
			expect(nextId(12, tally({ count = 5 }), far)).toBe("home5 met")
			local near = facts({ rebirths = 2, biomes = { "Meadow", "Swamp" }, coins = 600000 })
			expect(nextId(12, tally(), near)).toBe("canyon")
			-- What was done is paid first.
			expect(nextId(12, tally({ count = 5 }), near)).toBe("home5 met")
			expect(nextId(12, tally(), facts())).toBe("canyon met")
		end
	)
end)

describe("GoalRules.next after the list", function()
	it("asks for the big goals that can be done now, in order", function()
		local big = { rebirth3 = true }
		expect(nextId(LISTED, tally(), facts())).toBe("rebirth3 met")
		expect(nextId(LISTED, tally({ big = big }), facts())).toBe("canyonBeast")
		big = { rebirth3 = true, canyonBeast = true, mutant = true }
		expect(nextId(LISTED, tally({ big = big }), facts())).toBe("fullPen")
	end)

	it("pays any of them the moment it happens, whatever its turn", function()
		local big = { rebirth3 = true }
		local found = { frost_legendary = { Normal = true } }
		expect(nextId(LISTED, tally({ big = big }), facts({ collection = found }))).toBe(
			"legendary met"
		)
		expect(nextId(LISTED, tally({ big = big }), facts({ giant = true }))).toBe("giant met")
		expect(nextId(LISTED, tally({ big = big }), facts({ beasts = 10 }))).toBe("fullPen met")
		expect(
			nextId(
				LISTED,
				tally({ big = big }),
				facts({ collection = { meadow_common = { Crystal = true } } })
			)
		).toBe("mutant met")
	end)
end)

describe("GoalRules.next while the big goals are far", function()
	it("asks for the kinds of the Index when one or two are missing", function()
		local species = { "common", "uncommon", "rare", "epic" }
		local had: { [string]: unknown } = {}
		for _, biome in { "meadow", "swamp" } do
			for _, name in species do
				had[`{biome}_{name}`] = { Normal = true }
			end
		end
		had.swamp_epic = nil
		local left = tally({ big = allBut({ "species8" }) })
		expect(nextId(LISTED, left, facts({ collection = had }))).toBe("species8")
		had.swamp_rare = nil
		expect(nextId(LISTED, left, facts({ collection = had }))).toBe("home5")
	end)

	it("gives errands while the next rebirth is far, and asks for it when it is near", function()
		local left = tally({ big = allBut({ "rebirth4", "rebirth5", "frost" }) })
		expect(nextId(LISTED, left, facts({ speed = 40000, coins = 1000000 }))).toBe("home5")
		expect(nextId(LISTED, left, facts({ speed = 40000, coins = 1200000 }))).toBe("rebirth4")
		-- The one after it waits for its turn.
		expect(nextId(LISTED, left, facts({ rebirths = 4 }))).toBe("rebirth4 met")
		expect(nextId(LISTED, left, facts({ coins = 5000000 }))).toBe("frost")
	end)

	it("asks for a Legendary only while one can be got", function()
		local left = tally({ big = allBut({ "legendary", "giant" }) })
		expect(nextId(LISTED, left, facts())).toBe("home5")
		expect(nextId(LISTED, left, facts({ legendary = "Swamp" }))).toBe("legendary")
	end)

	it("asks for a beast of a biome only once it can be brought", function()
		local left = tally({ big = allBut({ "volcanoBeast" }) })
		expect(nextId(LISTED, left, facts())).toBe("home5")
		local within = { "Volcano" }
		expect(nextId(LISTED, left, facts({ biomes = ALL_BIOMES, within = within }))).toBe(
			"volcanoBeast"
		)
		-- Right after a rebirth: open, and too heavy still.
		expect(nextId(LISTED, left, facts({ biomes = ALL_BIOMES, within = {} }))).toBe("home5")
	end)
end)

describe("GoalRules.next and the last kinds of the Index", function()
	it("never asks for the last kinds of the Index, which take hours, and pays them", function()
		local had: { [string]: unknown } = {}
		for _, biome in { "meadow", "swamp", "canyon", "frost", "volcano" } do
			for _, name in { "common", "uncommon", "rare", "epic" } do
				had[`{biome}_{name}`] = { Normal = true }
			end
		end
		had.volcano_epic = nil
		local all = facts({ collection = had })
		expect(nextId(LISTED, tally({ big = allBut({ "species20" }) }), all)).toBe("home5")
		had.volcano_rare, had.volcano_uncommon, had.volcano_common = nil, nil, nil
		had.frost_epic = nil
		expect(nextId(LISTED, tally({ big = allBut({ "species16" }) }), all)).toBe("home5")
		had.frost_epic = { Normal = true }
		expect(nextId(LISTED, tally({ big = allBut({ "species16" }) }), all)).toBe("species16 met")
	end)
end)

describe("GoalRules.next and luck", function()
	it(
		"never leaves luck alone in the line: a mutation is asked for only while there is one",
		function()
			local left = tally({ big = allBut({ "mutant" }) })
			expect(nextId(LISTED, left, facts())).toBe("home5")
			expect(nextId(LISTED, left, facts({ mutant = true }))).toBe("mutant")
			local had = { meadow_common = { Golden = true } }
			expect(nextId(LISTED, left, facts({ collection = had }))).toBe("mutant met")
		end
	)
end)

describe("GoalRules.next and the Dream Bed", function()
	local NEW = { rebirths = 0, biomes = { "Meadow" }, collection = {}, canTuck = true }

	local function new(fields: Fields?): Goal.Facts
		return facts(with(table.clone(NEW) :: any, fields))
	end

	it("asks for a first nap right after the first beasts, in place of the next goal", function()
		expect(nextId(0, tally(), new({ beasts = 4 }))).toBe("beasts5")
		expect(nextId(0, tally(), new())).toBe("beasts5 met")
		expect(nextId(1, tally(), new())).toBe("nap")
		-- What is done already is paid first, but not before the trip that goes between.
		expect(nextId(1, tally(), new({ speed = 300 }))).toBe("nap")
		expect(nextId(1, tripsDone(), new({ speed = 300 }))).toBe("speed300 met")
	end)

	it("waits while no beast would grow", function()
		expect(nextId(1, tally(), new({ canTuck = false }))).toBe("rare1")
	end)

	it("pays the first nap once and goes on with the list", function()
		expect(nextId(1, tally(), new({ tucked = true }))).toBe("nap met")
		expect(nextId(1, tally({ big = { nap = true } }), new({ tucked = true }))).toBe("rare1")
	end)

	it("asks it too of who did the list long ago, and nothing else of Big before that", function()
		local late = facts({ canTuck = true, coins = 300000 })
		local left = tally({ big = allBut({ "nap", "drink" }) })
		expect(nextId(LISTED, left, late)).toBe("nap")
		expect(nextId(5, tally(), new({ speed = 0, coins = 300000, canTuck = false }))).toBe(
			"beasts8"
		)
		expect(nextId(5, tally(), new({ giant = true, canTuck = false }))).toBe("beasts8")
	end)

	it("is claimed from then on, and not before", function()
		local player = new({ tucked = true })
		local number = numberOf("nap")
		expect((GoalRules.claimed(number, 0, tally(), player))).toBeNil()
		expect({ GoalRules.claimed(number, 1, tally(), player) }).toEqual({
			Goals.Big[number - LISTED],
			true,
		} :: { any })
		expect((GoalRules.claimed(numberOf("giant"), 1, tally(), new({ giant = true })))).toBeNil()
	end)
end)

describe("GoalRules.next and what the player never tried", function()
	local LEFT = tally({ big = allBut({ "drink", "help", "rebirth4", "frost" }) })

	it("asks for a drink once the player has twice its price and saves for nothing near", function()
		-- With three rebirths one costs 150,000; the fourth asks for 1,500,000.
		expect(nextId(LISTED, LEFT, facts({ coins = 299999 }))).toBe("home5")
		expect(nextId(LISTED, LEFT, facts({ coins = 300000 }))).toBe("drink")
		expect(nextId(LISTED, LEFT, facts({ coins = 300000, drank = 3 }))).toBe("drink met")

		local near = facts({ coins = 1400000, speed = 1e9 })
		expect(nextId(LISTED, LEFT, near)).toBe("rebirth4")
		-- Four fifths of the price of Frost.
		expect(nextId(LISTED, LEFT, facts({ coins = 4400000, speed = 0 }))).toBe("frost")
	end)

	it("asks for a hand only while somebody calls, and before anything else", function()
		expect(nextId(LISTED, LEFT, facts())).toBe("home5")
		expect(nextId(LISTED, LEFT, facts({ calls = true, coins = 300000 }))).toBe("help")
		expect(nextId(LISTED, LEFT, facts({ helped = true }))).toBe("help met")
		expect(nextId(LISTED - 1, tally(), facts({ calls = true }))).never.toBe("help")
	end)

	it("asks for each of them once", function()
		local none = tally({ big = allBut({}) })
		local tried = facts({ calls = true, coins = 300000, drank = 3, helped = true })
		expect(nextId(LISTED, none, tried)).toBe("home5")
	end)
end)

describe("GoalRules.next for ever", function()
	it("goes round the errands once nothing else is left, and never has nothing", function()
		local ids = {}
		for errands = 0, #Goals.Errands do
			local all = tally({ big = allBut({}), errands = errands })
			table.insert(ids, nextId(LISTED, all, facts({ rebirths = 10, biomes = ALL_BIOMES })))
		end
		expect(ids).toEqual({
			"home5",
			"train",
			"rares3",
			"visit1",
			"swamp3",
			"upgrade",
			"epics2",
			"visit2",
			"home5",
		})
	end)

	it("has something for a profile that did more goals than there are", function()
		expect(nextId(LISTED + 7, tally({ big = allBut({}) }), facts())).toBe("home5")
	end)
end)

describe("GoalRules.progress", function()
	local function progress(id: string, player: Goal.Facts, count: number?): { number }
		local goal
		for _, goals in { Goals.List, Goals.Big, Goals.Errands } do
			for _, one in goals do
				goal = if one.Id == id then one else goal
			end
		end
		return {
			GoalRules.progress(
				assert(goal, "expected the goal"),
				player,
				tally({ count = count or 0 })
			),
		}
	end

	it("counts the coins of a biome, the beasts of the pen and those of an errand", function()
		expect(progress("frost", facts({ coins = 1100000 }))).toEqual({ 1100000, 5500000 })
		expect(progress("fullPen", facts())).toEqual({ 5, 10 })
		expect(progress("rares3", facts(), 2)).toEqual({ 2, 3 })
		expect(progress("species8", facts())).toEqual({ 1, 8 })
	end)

	it("counts the coins of the cheapest upgrade of a cart until one is bought", function()
		local levels = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
		expect(progress("cart", facts({ coins = 600, upgrades = levels }))).toEqual({ 600, 1500 })
		expect(progress("cart", facts({ coins = 9000, upgrades = levels }))).toEqual({ 1500, 1500 })
		local caged = table.clone(levels)
		caged.Cage = 1
		expect(progress("cart", facts({ coins = 0, upgrades = caged }))).toEqual({ 1, 1 })
	end)

	it("gives the share of the next rebirth, and none of the one after", function()
		local half = facts({ speed = 20000, coins = 1500000 })
		expect(progress("rebirth4", half)).toEqual({ 0.5, 1 })
		expect(progress("rebirth5", half)).toEqual({ 0, 1 })
	end)
end)

describe("GoalRules.claimed", function()
	-- "theirs", "met" or "no" for the goal `id`.
	local function claimed(id: string, done: number, of: Goal.Tally, player: Goal.Facts): string
		local goal, isMet = GoalRules.claimed(numberOf(id), done, of, player)
		if goal == nil then
			return "no"
		end
		expect(goal.Id).toBe(id)
		return if isMet then "met" else "theirs"
	end

	it("takes a big goal once, in any order, and only after the list", function()
		expect(claimed("giant", LISTED, tally(), facts({ giant = true }))).toBe("met")
		expect(claimed("giant", LISTED, tally(), facts())).toBe("theirs")
		expect(claimed("giant", LISTED - 1, tally(), facts({ giant = true }))).toBe("no")
		local had = tally({ big = { giant = true } })
		expect(claimed("giant", LISTED, had, facts({ giant = true }))).toBe("no")
	end)

	it("takes only the errand in course, once it is done", function()
		expect(claimed("rares3", 12, tally({ errands = 2, count = 3 }), facts())).toBe("met")
		expect(claimed("rares3", 12, tally({ errands = 2, count = 2 }), facts())).toBe("theirs")
		expect(claimed("rares3", 11, tally({ errands = 2, count = 3 }), facts())).toBe("no")
		expect(claimed("rares3", 12, tally({ errands = 3, count = 3 }), facts())).toBe("no")
	end)
end)

describe("GoalRules.reward of an errand", function()
	it("pays less than a goal does, and no less than the least", function()
		expect(GoalRules.reward(100, Goals.Errands[1])).toBe(1000)
		expect(GoalRules.reward(100, Goals.Big[1])).toBe(3000)
		expect(GoalRules.reward(0, Goals.Errands[1])).toBe(50)
	end)
end)

describe("GoalRules.reward of a first drink", function()
	it("gives back half of what one costs at each treadmill, whatever the pen makes", function()
		local drink = Goals.Big[numberOf("drink") - LISTED]
		for rebirths = 0, 10 do
			local price = TreadmillRules.drinkPrice(rebirths)
			expect(GoalRules.reward(1e9, drink, price)).toBe(price / 2)
			local big = { [GoalRules.drinkMark(price)] = true }
			expect(GoalRules.drinkPaid(tally({ big = big }))).toBe(price)
		end
		expect(GoalRules.drinkPaid(tally({ big = { drink = true, helped = true } }))).toBeNil()
	end)

	it("reads the first marks, which had the rebirths of who bought it", function()
		expect(GoalRules.drinkPaid(tally({ big = { drank0 = true } }))).toBe(2000)
		expect(GoalRules.drinkPaid(tally({ big = { drank10 = true } }))).toBe(80000000)
	end)
end)
