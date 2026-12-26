--!strict
-- Tests for the order of the goals up to the first rebirth (spec 013): a trip goes between any two others, and none
-- asks for long on the treadmill. Who obeyed them after the golden beast brought nothing home for four minutes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Treadmill = require(ReplicatedStorage.Shared.Config.Treadmill)
local GoalRules = require(ReplicatedStorage.Shared.Rules.GoalRules)
local Goal = require(ReplicatedStorage.Shared.Types.Goal)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- The longest that the treadmill keeps a new player from the next beast, in seconds, up to minute 10 and after it.
local MOST_SECONDS = 40
local LATER_SECONDS = 50
-- The stretch that ends in the rebirth: no beast waits behind it.
local LAST_SECONDS = 60
local MINUTE_10_SPEED = 1000
-- The Speed of who has just done the tutorial.
local FIRST_SPEED = 150
local FIRST_REBIRTH = "rebirth1"
local REBIRTH_SPEED = Rebirth.Steps[1].Speed
-- The trip right after the first mother: a rest, and near.
local REST = "epic9"

-- Who has nothing of what the goals count but `speed`.
local function facts(speed: number): Goal.Facts
	return {
		beasts = 4,
		speed = speed,
		rebirths = 0,
		upgrades = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		biomes = { "Meadow" },
		collection = { meadow_common = { Normal = true } },
		coins = 0,
		penSpace = 10,
		giant = false,
		drank = nil,
		helped = false,
		tucked = false,
		canTuck = true,
	}
end

local function isTrip(goal: Goal.Goal): boolean
	return goal.Task == "bring" or goal.Kind == "beasts" or goal.Kind == "epic"
end

-- Every goal that is asked, in order, of who does each one and nothing else, up to the first rebirth.
local function asked(): { Goal.Goal }
	local order: { Goal.Goal } = {}
	local done, tally = 0, { big = {}, giant = false, errands = 0, count = 0 }
	for _ = 1, 60 do
		local step = GoalRules.next(done, tally, facts(0))
		table.insert(order, step.goal)
		if step.goal.Id == FIRST_REBIRTH then
			return order
		elseif step.number > #Goals.List then
			tally.big[step.goal.Id] = true
		else
			done += 1
		end
	end
	error("the first rebirth is never asked for")
end

-- Those that somebody who did all before them has not done yet: the Epic and the eight beasts of the list come home
-- in the trips.
local function shown(): { Goal.Goal }
	local kept = {}
	for _, goal in asked() do
		if goal.Id ~= "epic" and goal.Id ~= "beasts8" then
			table.insert(kept, goal)
		end
	end
	return kept
end

describe("The order of the goals up to the first rebirth", function()
	it("begins with a beast and puts a trip between any two others", function()
		local order = shown()
		expect(isTrip(order[1])).toBe(true)
		for index = 2, #order do
			local before, goal = order[index - 1], order[index]
			-- The rebirth is ready as the last stretch ends.
			local hasTrip = isTrip(before) or isTrip(goal) or goal.Id == FIRST_REBIRTH
			expect({ before.Id, goal.Id, hasTrip }).toEqual({ before.Id, goal.Id, true })
		end
	end)

	it("never keeps the player long on the treadmill", function()
		local speed, perSecond = FIRST_SPEED, Treadmill.Levels[1].SpeedPerSecond
		for _, goal in shown() do
			if goal.Kind == "speed" then
				local seconds = (goal.Need - speed) / perSecond
				local most = if goal.Need >= REBIRTH_SPEED
					then LAST_SECONDS
					elseif goal.Need <= MINUTE_10_SPEED then MOST_SECONDS
					else LATER_SECONDS
				expect({ goal.Id, seconds <= most }).toEqual({ goal.Id, true })
				speed = goal.Need
			end
		end
		expect(speed).toBeGreaterThanOrEqual(MINUTE_10_SPEED)
	end)

	it("asks in the first one for more beasts than the tutorial leaves", function()
		expect(asked()[1].Need).toBe(5)
	end)

	it("has a beast laid for each trip, and near for the first ones", function()
		local isFirst = true
		for _, goal in shown() do
			isFirst = isFirst and goal.Id ~= "epic5"
			if isTrip(goal) then
				local lay = assert(goal.Lay, `{goal.Id} has no beast laid`)
				expect({ goal.Id, not isFirst or lay.Along <= 0.2 }).toEqual({ goal.Id, true })
			end
		end
	end)
end)

describe("The last trips before the first rebirth", function()
	it("go deeper each time, but for the rest after the first mother", function()
		local deepest, rested, last, isPast = 0, 0, 0, false
		for _, goal in shown() do
			isPast = isPast or goal.Id == "epic5"
			local lay = goal.Lay
			if isPast and lay then
				if goal.Id == REST then
					expect(lay.Along).toBeLessThanOrEqual(0.1)
					deepest, rested = lay.Along, lay.Along
				else
					expect({ goal.Id, lay.Along > deepest }).toEqual({ goal.Id, true })
					deepest = lay.Along
				end
				last = lay.Along
			end
		end
		expect(rested).toBeGreaterThan(0)
		-- As far as the pace of Trips.spec lets it.
		expect(last).toBeGreaterThanOrEqual(0.45)
	end)

	it("lays a beast unlike the one before from the golden Epic on", function()
		local before, isPast, kinds, seen = "", false, 0, {}
		for _, goal in shown() do
			isPast = isPast or goal.Id == "epic4"
			local lay = goal.Lay
			if isPast and lay then
				local kind = `{lay.Species} {lay.Mutation or ""} {lay.Size or ""}`
				expect(kind).never.toBe(before)
				kinds += if seen[kind] then 0 else 1
				before, seen[kind] = kind, true
			end
		end
		expect(kinds).toBe(8)
	end)
end)
