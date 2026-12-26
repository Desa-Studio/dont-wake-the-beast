--!strict
-- Tests for the goals that go between those of the list (spec 013): their turn, what they count and who never sees
-- them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

type Fields = { [string]: unknown }

-- Reason: the fields a case changes are merged by name.
local function with(base: Fields, fields: Fields?): any
	for field, value in fields or {} do
		base[field] = value
	end
	return base
end

local function facts(fields: Fields?): Goal.Facts
	return with({
		beasts = 5,
		speed = 0,
		rebirths = 0,
		upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		biomes = { "Meadow" },
		collection = {},
		coins = 0,
		penSpace = 10,
		giant = false,
		helped = false,
	}, fields)
end

local function tally(big: { string }, count: number?): Goal.Tally
	local marks = {}
	for _, id in big do
		marks[id] = true
	end
	return { big = marks, giant = false, errands = 0, count = count or 0 }
end

local function nextId(done: number, of: Goal.Tally, player: Goal.Facts): string
	local step = GoalRules.next(done, of, player)
	return if step.isMet then `{step.goal.Id} met` else step.goal.Id
end

local function numberOf(id: string): number
	for index, goal in Goals.Big do
		if goal.Id == id then
			return #Goals.List + index
		end
	end
	error(`no big goal "{id}"`)
end

describe("GoalRules.next between the goals of the list", function()
	it("sends for a beast after the nap and before the treadmill", function()
		expect(nextId(1, tally({}), facts({ canTuck = true }))).toBe("nap")
		expect(nextId(1, tally({ "nap" }), facts({ canTuck = true }))).toBe("rare1")
		expect(nextId(1, tally({ "nap", "rare1" }), facts())).toBe("speed300")
	end)

	it("asks for the nap only there, or once no trip goes between any more", function()
		local ready = facts({ canTuck = true })
		expect(nextId(1, tally({ "rare1" }), ready)).toBe("speed300")
		expect(nextId(2, tally({}), ready)).toBe("epic1")
		expect(nextId(3, tally({ "epic2" }), ready)).toBe("stretch400")
		expect(nextId(6, tally({}), ready)).toBe("epic8")
		expect(nextId(3, tally({}), facts({ canTuck = true, rebirths = 1 }))).toBe("speed1000 met")
		expect(nextId(7, tally({}), facts({ canTuck = true, rebirths = 1 }))).toBe("nap")
		-- Who tucks one in by themselves is paid, whenever it is.
		expect(nextId(3, tally({}), facts({ tucked = true }))).toBe("nap met")
	end)

	it("counts what came home since it was asked for, whatever the pen has", function()
		local rich = facts({ beasts = 9, collection = { meadow_rare = { Normal = true } } })
		expect(nextId(1, tally({}), rich)).toBe("rare1")
		expect(nextId(1, tally({}, 1), rich)).toBe("rare1 met")
	end)

	it("keeps its turn before a goal of the list that is met already", function()
		expect(nextId(1, tally({}), facts({ speed = 5000 }))).toBe("rare1")
		expect(nextId(1, tally({ "rare1" }), facts({ speed = 5000 }))).toBe("speed300 met")
	end)

	it("asks of who was halfway for what they had left, and for no goal twice", function()
		-- 634 of 1,000, with nothing of the new ones: a trip before each stretch.
		local half = facts({ speed = 634 })
		expect(nextId(3, tally({}), half)).toBe("epic2")
		expect(nextId(3, tally({ "epic2" }), half)).toBe("stretch400 met")
		expect(nextId(4, tally({}), half)).toBe("epic")
		expect(nextId(5, tally({}), half)).toBe("beasts8")
	end)

	it("is not for who did a rebirth, as what goes before it", function()
		local reborn = facts({ rebirths = 1 })
		for done = 0, 5 do
			expect({ done, nextId(done, tally({}), reborn) }).toEqual({
				done,
				`{Goals.List[done + 1].Id} met`,
			})
		end
	end)
end)

describe("GoalRules.claimed between the goals of the list", function()
	it("is theirs only in its turn, and met only with a beast brought", function()
		local number = numberOf("rare1")
		expect((GoalRules.claimed(number, 0, tally({}, 1), facts()))).toBeNil()
		expect((GoalRules.claimed(number, 2, tally({}, 1), facts()))).toBeNil()
		expect((GoalRules.claimed(number, 1, tally({ "rare1" }, 1), facts()))).toBeNil()
		local _, isMet = GoalRules.claimed(number, 1, tally({}), facts())
		expect(isMet).toBe(false)
		_, isMet = GoalRules.claimed(number, 1, tally({}, 1), facts())
		expect(isMet).toBe(true)
	end)

	it("does not let one of the list go before it", function()
		expect((GoalRules.claimed(2, 1, tally({}), facts({ speed = 5000 })))).toBeNil()
		local goal, isMet = GoalRules.claimed(2, 1, tally({ "rare1" }), facts({ speed = 5000 }))
		expect(assert(goal).Id).toBe("speed300")
		expect(isMet).toBe(true)
	end)
end)
