--!strict
-- Tests for how long the arrows of a goal lead (R011-AK): until that goal is met or collected, whatever the line
-- asks for meanwhile.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local MEADOW = -WorldLayout.biome("Meadow").start
local LISTED = #Goals.List
-- The player of the specs has another user id.
local SOMEBODY = 77
-- More than two of the first Energy Drink cost.
local RICH = 50000

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local lost: { boolean }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	lost = {}
	ctx.TutorialView.Lost:Connect(function(isTaken: boolean)
		table.insert(lost, isTaken)
	end)
	harness.ownPosition = Vector3.new(0, 3, MEADOW + 40)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Every big goal done but `left`, and the first errand with `count` of what it asks.
local function tally(left: string, count: number, errands: number?): unknown
	local big = {}
	for _, goal in Goals.Big do
		if goal.Id ~= left then
			big[goal.Id] = true
		end
	end
	return { big = big, giant = false, errands = errands or 0, count = count }
end

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

-- Has a player who may still do the big goal `left`, with little Speed or a lot.
local function play(left: string, speed: number)
	push({
		plot = 4,
		goals = LISTED,
		goalTally = tally(left, 0),
		biomes = { "Meadow" },
		speed = speed,
		coins = 0,
	})
end

local function goalNow(): string
	return assert(ctx.GoalControls.view(), "expected a goal").goal.Id
end

-- Lets `seconds` go by, in steps as long as a look of the arrow.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 2) do
		harness.clock:advance(0.5)
		harness.frame:Fire(0.5)
	end
end

local function beast(attributes: { [string]: unknown }): Model
	local model =
		ClientHarness.beast(harness, "Sleeping", Vector3.new(5, 2, MEADOW - 60) - harness.here)
	for name, value in attributes do
		model:SetAttribute(name, value)
	end
	task.wait()
	return model
end

local function takeAway(model: Model)
	model:SetAttribute("Carrier", SOMEBODY)
	model:SetAttribute("State", "Carried")
end

describe("GoalControls.lead while the line asks for something else", function()
	it("goes on, until what it was asked for is done", function()
		play("drink", 5000)
		beast({})
		expect(goalNow()).toBe("home5")
		ctx.GoalControls.lead()
		wait(1)
		push({ coins = RICH })
		expect(goalNow()).toBe("drink")
		wait(3)
		expect(ctx.TutorialView.isLeading()).toBe(true)

		push({ goalTally = tally("drink", 5) })
		wait(1)
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("ends once it is collected, though another one is in course", function()
		play("drink", 5000)
		beast({})
		ctx.GoalControls.lead()
		wait(1)
		push({ coins = RICH, goalTally = tally("drink", 0, 1) })
		wait(1)
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)
end)

describe("GoalControls.lead to one that somebody else takes", function()
	it("says it of one with a mutation, whose goal goes away with it", function()
		play("mutant", 5000)
		local mutant = beast({ Mutation = "Golden" })
		wait(2)
		expect(goalNow()).toBe("mutant")
		ctx.GoalControls.lead()
		wait(1)
		takeAway(mutant)
		-- The goal may hear of it before the arrow does.
		ClientHarness.advance(harness, 1.1)
		expect(goalNow()).toBe("home5")
		wait(3)
		expect(lost).toEqual({ true })
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("says it of a Legendary", function()
		play("legendary", 50000)
		push({ legendary = { species = "meadow_legendary", biome = "Meadow" } })
		local legendary = beast({ Species = "meadow_legendary" })
		expect(goalNow()).toBe("legendary")
		ctx.GoalControls.lead()
		wait(1)
		takeAway(legendary)
		push({}, { "legendary" })
		wait(3)
		expect(lost).toEqual({ true })
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)
end)

local VIEW = {
	species = "meadow_legendary",
	biome = "Meadow",
	at = { x = 20, z = MEADOW - 380 },
}

-- Asks for the way to it with `speed` and five Calms, and follows it for a moment.
local function follow(speed: number)
	play("legendary", speed)
	push({ calmCharges = 5, legendary = VIEW })
	expect(goalNow()).toBe("legendary")
	ctx.GoalControls.lead()
	wait(1)
	expect(ctx.TutorialView.isLeading()).toBe(true)
end

describe("GoalControls.lead to a Legendary that is too far to be on this client", function()
	it("ends, and says that somebody got it", function()
		follow(50000)
		push({}, { "legendary" })
		wait(1)
		expect(lost).toEqual({ true })
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("ends, and says that it is gone, when another one takes its place at dawn", function()
		follow(50000)
		push({
			legendary = {
				species = VIEW.species,
				biome = "Meadow",
				at = { x = -40, z = MEADOW - 350 },
			},
		})
		wait(1)
		expect(lost).toEqual({ false })
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("says nothing to who gets it themselves", function()
		follow(50000)
		local bar = { id = "b1", species = VIEW.species, value = 100, at = 1000, rate = 1 }
		push({ cargo = { "b1" }, trip = { bar } }, { "legendary" })
		wait(1)
		expect(lost).toEqual({})
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("goes on when the same one is told again", function()
		follow(50000)
		push({ legendary = { species = VIEW.species, biome = "Meadow", at = table.clone(VIEW.at) } })
		wait(1)
		expect(lost).toEqual({})
		expect(ctx.TutorialView.isLeading()).toBe(true)
	end)
end)

describe("GoalControls.lead to a Legendary for who spent the Calms it takes", function()
	it("ends without a word, with it in sight", function()
		follow(999)
		local offset = Vector3.new(VIEW.at.x, 2, VIEW.at.z) - harness.here
		ClientHarness.beast(harness, "Sleeping", offset):SetAttribute("Species", VIEW.species)
		task.wait()
		wait(1)
		push({ calmCharges = 0 })
		wait(5)
		expect(lost).toEqual({})
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("ends without a word before it is in sight too", function()
		follow(999)
		push({ calmCharges = 0 })
		wait(1)
		expect(lost).toEqual({})
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)
end)

describe("GoalControls.lead to a Legendary whose place another one takes", function()
	it("says that it is gone though the player cannot get the new one home", function()
		-- Enough for the near corner, and not for the far one.
		play("legendary", 300)
		local near = { species = "meadow_legendary", biome = "Meadow", at = { x = -20, z = -402 } }
		push({ calmCharges = 5, legendary = near })
		expect(goalNow()).toBe("legendary")
		ctx.GoalControls.lead()
		wait(1)
		local closed = { species = "swamp_legendary", biome = "Swamp", at = { x = 0, z = -840 } }
		push({ legendary = closed })
		wait(1)
		expect(lost).toEqual({ false })
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)
end)
