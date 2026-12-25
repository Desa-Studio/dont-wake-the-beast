--!strict
-- Tests for GoalControls past the list (spec 009): the errands and the big goals as the client works them
-- out, their claims, and where each one leads.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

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

local CLIENT = StarterPlayer.StarterPlayerScripts.Client
local LISTED, BIG = #Goals.List, #Goals.Big

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

-- Every big goal done but those of `left`, and an errand, the `errands` + 1, with `count` of what it asks.
local function tally(errands: number, count: number, left: { string }?): unknown
	local big = {}
	for _, goal in Goals.Big do
		if not (left and table.find(left, goal.Id)) then
			big[goal.Id] = true
		end
	end
	return { big = big, giant = false, errands = errands, count = count }
end

-- The goal in course as "<Id> <have>/<need> <met or not>".
local function shown(): string
	local view = assert(ctx.GoalControls.view(), "expected a goal")
	return `{view.goal.Id} {view.have}/{view.need} {view.isMet}`
end

describe("GoalControls past the list", function()
	it("shows the errand in course and how far it is", function()
		push({ goals = LISTED, goalTally = tally(2, 2) })
		expect(shown()).toBe("rares3 2/3 false")

		push({ goalTally = tally(2, 3) })
		expect(shown()).toBe("rares3 3/3 true")
	end)

	it("shows a biome with its coins once they are near", function()
		push({ goals = LISTED, goalTally = tally(0, 0, { "frost" }), coins = 1000 })
		expect(shown()).toBe("home5 0/5 false")

		push({ coins = 5000000 })
		expect(shown()).toBe("frost 5000000/5500000 false")
	end)

	it("ignores a tally that is not one", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		push({ goals = LISTED, goalTally = tally(2, 2) })
		for _, value in
			{ 7, { big = {} }, { big = 1, giant = true, errands = 0, count = 0 } } :: { any }
		do
			push({ goalTally = value })
		end
		expect(shown()).toBe("rares3 2/3 false")
		expect(#warn.mock.calls).toBe(3)
	end)
end)

describe("GoalControls and the first beast of a biome", function()
	it("asks for it once the player gets it home, also with the Calms they have", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "canyonBeast" }),
			biomes = { "Meadow", "Swamp", "Canyon" },
			speed = 1500,
			calmCharges = 0,
		})
		expect(shown()).toBe("home5 0/5 false")

		push({ calmCharges = 5 })
		expect(shown()).toBe("canyonBeast 0/1 false")
	end)
end)

describe("GoalControls and a Legendary that sleeps", function()
	it("proposes it only to who may go there and can get it home", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "legendary" }),
			biomes = { "Meadow" },
			speed = 0,
			legendary = { species = "meadow_legendary", biome = "Meadow" },
		})
		expect(shown()).toBe("home5 0/5 false")

		push({ speed = 50000 })
		expect(shown()).toBe("legendary 0/1 false")

		push({ legendary = { species = "swamp_legendary", biome = "Swamp" } })
		expect(shown()).toBe("home5 0/5 false")
		push({ biomes = { "Meadow", "Swamp" } })
		expect(shown()).toBe("legendary 0/1 false")
		push({}, { "legendary" })
		expect(shown()).toBe("home5 0/5 false")
	end)

	it("proposes it to who gets it home with the Calms they have, while they have them", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "legendary" }),
			biomes = { "Meadow" },
			speed = 2227,
			calmCharges = 5,
			legendary = { species = "meadow_legendary", biome = "Meadow" },
		})
		expect(shown()).toBe("legendary 0/1 false")

		push({ calmCharges = 0 })
		expect(shown()).toBe("home5 0/5 false")
	end)
end)

describe("GoalControls and what the player can get home", function()
	it("asks for a beast of Frost once the Speed that a rebirth took is back", function()
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "frostBeast" }),
			biomes = { "Meadow", "Swamp", "Canyon", "Frost" },
			speed = 0,
		})
		expect(shown()).toBe("home5 0/5 false")

		push({ speed = 50000 })
		expect(shown()).toBe("frostBeast 0/1 false")
	end)

	it("says that it changed when the cart, the Calm or the plot do", function()
		push({ plot = 4, goals = LISTED, goalTally = tally(0, 0) })
		local cage = { value = 100, at = 1000, rate = 0 }
		local news: { { [string]: unknown } } = {
			{ cart = { index = 1, slots = 2, mode = "out", cage = cage, cageMax = 100 } },
			{ calmCharges = 1 },
			{ plot = 5 },
		}
		for _, values in news do
			local changes = 0
			local listening = ctx.GoalControls.Changed:Connect(function()
				changes += 1
			end)
			push(values)
			listening:Disconnect()
			expect({ values, changes > 0 }).toEqual({ values, true })
		end
	end)
end)

describe("GoalControls.claim past the list", function()
	it("claims each round of an errand once", function()
		harness.answers.ClaimGoal = function(): unknown
			return { ok = true, value = 50 }
		end
		push({ goals = LISTED, goalTally = tally(0, 5) })
		ctx.GoalControls.claim()
		ctx.GoalControls.claim()
		expect(#harness.sent).toBe(1)
		expect(harness.sent[1].args).toEqual({ goal = LISTED + BIG + 1 })
		expect(ctx.GoalControls.isClaiming()).toBe(true)

		-- The same errand, a whole round later.
		push({ goalTally = tally(#Goals.Errands, 5) })
		expect(ctx.GoalControls.isClaiming()).toBe(false)
		ctx.GoalControls.claim()
		expect(harness.sent[2].args).toEqual({ goal = LISTED + BIG + 1 })
	end)
end)

describe("GoalControls.lead past the list", function()
	it("leads to where each errand is done", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		local wanted = {
			{ "Beast", { isEpic = false } },
			{ "Treadmill", { isEpic = false } },
			{ "Beast", { isEpic = false, rarity = "Rare" } },
			{ "Giant", { isEpic = false, giant = "Bull" } },
			{ "Beast", { isEpic = false, biome = "Swamp" } },
			{ "Upgrades", { isEpic = false } },
			{ "Beast", { isEpic = false, rarity = "Epic" } },
			{ "Giant", { isEpic = false, giant = "Crocodile" } },
		}
		push({ biomes = { "Meadow", "Swamp" } })
		for turn, way in wanted :: { any } do
			push({ goals = LISTED, goalTally = tally(turn - 1, 0) })
			ctx.GoalControls.lead()
			expect(leadTo).toHaveBeenLastCalledWith(way[1], way[2], expect.any("function"))
		end
	end)
end)

describe("GoalControls and a beast with a mutation", function()
	local MEADOW = -WorldLayout.biome("Meadow").start
	-- Longer than it takes to look again.
	local LOOK = 1.1

	it("proposes one while it sleeps near and the player can bring it, and leads there", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		harness.ownPosition = Vector3.new(0, 3, MEADOW + 40)
		push({
			plot = 4,
			goals = LISTED,
			goalTally = tally(0, 0, { "mutant" }),
			biomes = { "Meadow" },
			speed = 5000,
		})
		ClientHarness.advance(harness, LOOK)
		expect(shown()).toBe("home5 0/5 false")

		local at = Vector3.new(5, 2, MEADOW - 10) - harness.here
		local beast = ClientHarness.beast(harness, "Sleeping", at)
		beast:SetAttribute("Mutation", "Golden")
		task.wait()
		ClientHarness.advance(harness, LOOK)
		expect(shown()).toBe("mutant 0/1 false")
		ctx.GoalControls.lead()
		expect(leadTo).toHaveBeenLastCalledWith(
			"Beast",
			{ isEpic = false, isMutant = true },
			expect.any("function")
		)

		-- Somebody else took it.
		beast:Destroy()
		task.wait()
		ClientHarness.advance(harness, LOOK)
		expect(shown()).toBe("home5 0/5 false")
	end)
end)

describe("GoalControls and the Dream Bed", function()
	it("asks for a first nap once a beast would grow, and opens the pen for it", function()
		push({ goals = 1, pen = { { species = "meadow_rare", size = "Large" } } })
		expect(shown()).toBe("speed300 0/300 false")

		push({ pen = { { species = "meadow_rare" } } })
		expect(shown()).toBe("nap 0/1 false")
		ctx.GoalControls.lead()
		expect(ctx.PanelControls.current()).toBe("Pen")
	end)

	it("is not asked for while the bed is closed", function()
		push({ goals = 1, pen = { { species = "meadow_rare" } }, switchedOff = { Bed = true } })
		expect(shown()).toBe("speed300 0/300 false")
	end)

	it("is met as the server says that one slept, and is not asked again", function()
		local slept = { big = { tucked = true }, giant = false, errands = 0, count = 0 }
		push({ goals = 1, pen = { { species = "meadow_rare" } }, goalTally = slept })
		expect(shown()).toBe("nap 1/1 true")

		push({
			goalTally = {
				big = { tucked = true, nap = true },
				giant = false,
				errands = 0,
				count = 0,
			},
		})
		expect(shown()).toBe("speed300 0/300 false")
	end)
end)

describe("GoalControls and a first nap that nobody takes", function()
	local ASKED = { goals = 1, pen = { { species = "meadow_rare" } } }

	-- Lets `seconds` go by, a look at a time.
	local function wait(seconds: number)
		for _ = 1, seconds do
			ClientHarness.advance(harness, 1)
		end
	end

	it("gives way to the next goal after a while in sight, and stays away", function()
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		wait(Goals.NapSeconds - 5)
		expect(shown()).toBe("nap 0/1 false")
		local changes = 0
		ctx.GoalControls.Changed:Connect(function()
			changes += 1
		end)
		wait(10)
		expect(shown()).toBe("speed300 0/300 false")
		expect(changes).toBe(1)

		push({ pen = { { species = "meadow_rare" }, { species = "meadow_epic" } } })
		expect(shown()).toBe("speed300 0/300 false")
	end)

	it("counts only while the line of goals says it whole", function()
		push(ASKED)
		ctx.GoalControls.noteShown(nil)
		wait(Goals.NapSeconds)
		ctx.GoalControls.noteShown("rebirth")
		wait(Goals.NapSeconds)
		expect(shown()).toBe("nap 0/1 false")
	end)

	it("is still paid to who tucks one in later", function()
		push(ASKED)
		ctx.GoalControls.noteShown("nap")
		wait(Goals.NapSeconds + 5)
		push({ goalTally = { big = { tucked = true }, giant = false, errands = 0, count = 0 } })
		expect(shown()).toBe("nap 1/1 true")
	end)
end)

describe("GoalControls and what the player never tried", function()
	it("leads to the treadmill for a first drink, and says what it gives back", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		push({ goals = LISTED, goalTally = tally(0, 0, { "drink" }), coins = 4000 })
		expect(shown()).toBe("drink 0/1 false")
		ctx.GoalControls.lead()
		expect(leadTo).toHaveBeenLastCalledWith(
			"Treadmill",
			{ isEpic = false },
			expect.any("function")
		)

		-- Reason: the marks of a tally go by name.
		local drank = tally(0, 0, { "drink" }) :: any
		drank.big.drank0 = true
		push({ goalTally = drank, coins = 2000, rebirths = 1 })
		expect(shown()).toBe("drink 1/1 true")
		expect(assert(ctx.GoalControls.view(), "expected a goal").reward).toBe(1000)
	end)

	it("asks to help while somebody calls, and says that it changed", function()
		local HelpCalls = require(CLIENT.UI.World.HelpCalls)
		push({ goals = LISTED, goalTally = tally(0, 0, { "help" }) })
		expect(shown()).toBe("home5 0/5 false")
		local changes = 0
		ctx.GoalControls.Changed:Connect(function()
			changes += 1
		end)

		HelpCalls.set(true)
		HelpCalls.set(true)
		expect({ shown(), changes }).toEqual({ "help 0/1 false", 1 } :: { any })
		HelpCalls.set(false)
		expect({ shown(), changes }).toEqual({ "home5 0/5 false", 2 } :: { any })
	end)
end)
