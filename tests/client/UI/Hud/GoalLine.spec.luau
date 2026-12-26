--!strict
-- Tests for GoalLine (spec 006): what the player should do next, how far they are, and the button that
-- pays it or shows the way.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local tripsDone = require(ReplicatedStorage.Tests.fixtures.TripsDone)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Frame
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	ShopSteps.pushRaw(harness, { goalTally = tripsDone() })
	stage = Stage.mount()
	screen = require(UI.Hud.GoalLine).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown }, cleared: { string }?)
	ShopSteps.pushRaw(harness, values, cleared)
end

local function text(): string
	return Probe.buttonText(root, "GoalButton")
end

-- What the bar under the button says.
local function tag(): string
	return Probe.buttonText(root, "GoalBar")
end

local function press()
	Probe.handlers(watch, root, "GoalButton").activate(nil)
end

describe("GoalLine", function()
	it("shows nothing in the tutorial, and the first goal as it ends", function()
		push({ tutorial = { step = 6, goal = "upgrade" }, speed = 200 })
		expect(root.Visible).toBe(false)

		push({ goals = 0 }, { "tutorial" })

		expect(root.Visible).toBe(true)
		expect(text()).toBe("Bring home 5 beasts")
		expect(Probe.shows(root, "0/5")).toBe(true)
	end)

	it("waits while a golden beast does, though the steps are done", function()
		push({ tutorial = { step = 6, goal = "golden" }, goals = 0 })
		expect(root.Visible).toBe(false)

		push({}, { "tutorial" })
		expect(root.Visible).toBe(true)
	end)

	it("says how far the player is as they train", function()
		push({
			goals = 1,
			speed = 150,
			training = { speed = 150, at = harness.clock:now(), rate = 5, boostedUntil = 0 },
		})
		expect(Probe.shows(root, "150/300")).toBe(true)

		ClientHarness.advance(harness, 10)

		expect(Probe.shows(root, "200/300")).toBe(true)
	end)

	it("counts nothing for what is done at once", function()
		push({ goals = 4 })
		expect(text()).toBe("Bring home an Epic")
		expect(Probe.shows(root, "0/1")).toBe(false)
	end)

	it("counts the coins of a biome", function()
		push({ goals = 7, rebirths = 1, coins = 12000 })
		expect(text()).toBe("Unlock Swamp")
		expect(Probe.shows(root, "12K/40K")).toBe(true)
	end)
end)

describe("GoalLine out of the way", function()
	it("goes away with a beast in the arms and comes back without it", function()
		push({ goals = 1 })
		ShopSteps.carry(harness, 1)
		expect(root.Visible).toBe(false)

		push({ trip = {} })
		expect(root.Visible).toBe(true)
	end)

	it("is silent under a panel", function()
		push({ goals = 1 })
		ctx.PanelControls.open("Shop")
		expect(root.Visible).toBe(false)
		ctx.PanelControls.close()
		expect(root.Visible).toBe(true)
	end)

	it("always has something to do after the last goal of the list", function()
		push({ goals = 13, rebirths = 10 })
		expect(root.Visible).toBe(true)
		expect({ text(), tag() }).toEqual({ "Rebirth 3: more Speed!", "Claim 50!" })

		local big = {}
		for _, goal in require(ReplicatedStorage.Shared.Config.Goals).Big do
			big[goal.Id] = true
		end
		push({ goalTally = { big = big, giant = true, errands = 2, count = 1 } })
		expect(text()).toBe("Bring home 3 Rares")
		expect(Probe.shows(root, "1/3")).toBe(true)

		push({
			biomes = { "Meadow", "Swamp" },
			goalTally = { big = big, giant = true, errands = 7, count = 0 },
		})
		expect(text()).toBe("Visit the Croc!")
	end)
end)

describe("GoalLine pressed", function()
	it("leads to where the goal is done", function()
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		push({ goals = 2 })
		press()
		expect(lead).toHaveBeenCalledTimes(1)
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("claims a goal that is met, waits and shows the next one", function()
		push({ goals = 1, speed = 450, uncollected = { value = 0, at = 1000, rate = 4 } })
		expect({ text(), tag() }).toEqual({ "Reach 300 Speed", "Claim 50!" })

		press()
		expect(harness.sent[1].args).toEqual({ goal = 2 })
		expect({ text(), tag() }).toEqual({ "Reach 300 Speed", "Waiting…" })
		expect(Probe.isEnabled(root, "GoalButton")).toBe(false)

		push({ goals = 2 })
		expect(text()).toBe("Buy 3 upgrades")
		expect(Probe.isEnabled(root, "GoalButton")).toBe(true)
	end)

	it("sends who can rebirth to the circle, once there is nothing to claim", function()
		local lead = jest.spyOn(ctx.GoalControls, "leadToRebirth")
		push({ goals = 1, speed = 2000, coins = 20000 })
		expect(tag()).toBe("Claim 50!")

		push({ goals = 2 })
		expect(text()).toBe("Ready to rebirth!")
		press()
		expect(lead).toHaveBeenCalledTimes(1)
	end)
end)

describe("GoalLine on the treadmill", function()
	local function train(goals: number, speed: number)
		local at = harness.clock:now()
		local training = { speed = speed, at = at, rate = 0, boostedUntil = 0 }
		push({ goals = goals, speed = speed, training = training })
	end

	it("keeps to itself what is done elsewhere, until the player steps off", function()
		train(2, 100)
		expect(root.Visible).toBe(false)
		push({}, { "training" })
		expect(root.Visible).toBe(true)
	end)

	it("says what is done there and what can be claimed", function()
		train(1, 100)
		expect(text()).toBe("Reach 300 Speed")
		train(1, 300)
		expect(tag()).toContain("Claim")
	end)

	it("says to step off the treadmill to who asks for the way from it", function()
		local Toast = require(UI.Primitives.Toast)
		local show = jest.spyOn(Toast, "show").mockImplementation(function() end)
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		push({
			goals = 2,
			speed = 2000,
			coins = 20000,
			training = { speed = 2000, at = harness.clock:now(), rate = 5, boostedUntil = 0 },
		})
		expect(text()).toBe("Ready to rebirth!")
		press()
		expect(show).toHaveBeenCalledWith("Step off the treadmill first.", "bad")
		expect(lead).never.toHaveBeenCalled()
	end)
end)

describe("GoalLine and several goals met at once", function()
	it("says of each one what it is for, though all of them pay the same", function()
		push({
			goals = 1,
			speed = 1200,
			upgrades = { Pen = 1, Feeder = 1, CalmKit = 1, SoftGrip = 0, Cage = 0, Suspension = 0 },
			uncollected = { value = 0, at = 1000, rate = 18.2 },
		})
		local said = {}
		for done = 1, 3 do
			push({ goals = done })
			table.insert(said, `{text()}: {tag()}`)
		end
		expect(said).toEqual({
			"Reach 300 Speed: Claim 218!",
			"Buy 3 upgrades: Claim 218!",
			"Reach 1,000 Speed: Claim 218!",
		})
	end)
end)

describe("GoalLine and a first nap in the Dream Bed", function()
	it("opens the pen, once the player steps off the treadmill", function()
		local training = { speed = 0, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
		local none = { big = {}, giant = false, errands = 0, count = 0 }
		push({
			goals = 1,
			goalTally = none,
			pen = { { species = "meadow_rare" } },
			training = training,
		})
		expect(root.Visible).toBe(false)

		push({}, { "training" })
		expect(text()).toBe("Tuck a beast in bed!")
		press()
		expect(ctx.PanelControls.current()).toBe("Pen")
	end)
end)

describe("GoalLine for who comes back", function()
	it("asks first for what the pen made, over any claim, and then for the rest", function()
		push({
			plot = 1,
			goals = 1,
			speed = 2000,
			coins = 20000,
			absence = { coins = 393100, seconds = 7200, isMost = true },
			uncollected = { value = 393100, at = harness.clock:now(), rate = 0 },
		})
		expect(text()).toBe("Collect 393.1K!")
		local lead = jest.spyOn(ctx.GoalControls, "leadToPrize")
		press()
		expect(lead).toHaveBeenCalledTimes(1)

		push({ uncollected = { value = 0, at = harness.clock:now(), rate = 0 }, coins = 413100 })
		expect(text()).toBe("Reach 300 Speed")
	end)
end)

describe("GoalLine for who can rebirth with the coins of a biome at hand", function()
	it("asks for the biome, which a rebirth would put far away, until it is open", function()
		push({
			goals = 11,
			rebirths = 1,
			speed = 9000,
			biomes = { "Meadow", "Swamp" },
			coins = 678800,
		})
		expect(text()).toBe("Unlock Canyon")
		expect(Probe.shows(root, "678.8K/750K")).toBe(true)
		local lead = jest.spyOn(ctx.GoalControls, "leadToBiome")
		press()
		expect(lead).toHaveBeenCalledTimes(1)

		push({ biomes = { "Meadow", "Swamp", "Canyon" }, coins = 200000 })
		expect(text()).toBe("Ready to rebirth!")
	end)
end)

describe("GoalLine while somebody calls for help", function()
	it("says to look for their sign, and draws no second way there", function()
		local Toast = require(UI.Primitives.Toast)
		local show = jest.spyOn(Toast, "show").mockImplementation(function() end)
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		push({ goals = 13 })
		require(UI.World.HelpCalls).set(true)
		expect(text()).toBe("Calm a friend's beast")
		press()
		expect(show).toHaveBeenCalledWith("Look for the blue Help! sign", "good")
		expect(lead).never.toHaveBeenCalled()
	end)
end)

describe("GoalLine and a first Energy Drink", function()
	it("says where it is bought and leads there; on the treadmill its button shows", function()
		local Toast = require(UI.Primitives.Toast)
		local show = jest.spyOn(Toast, "show").mockImplementation(function() end)
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		push({ goals = 13, coins = 4000 })
		expect(text()).toBe("Try an Energy Drink")
		press()
		expect(show).toHaveBeenLastCalledWith("Get on your treadmill to buy it!", "good")
		expect(lead).toHaveBeenCalledTimes(1)

		local training = { speed = 0, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
		push({ training = training })
		press()
		expect(show).toHaveBeenCalledTimes(1)
	end)
end)

describe("GoalLine and a first nap", function()
	local ASKED = {
		goals = ShopSteps.before("speed800"),
		rebirths = 1,
		pen = { { species = "meadow_rare" } },
		penCapacity = 10,
	}

	local function pulses(): boolean
		return require(UI.Motion).activeCount() > 0
	end

	it("calls while it is asked for, and not on the treadmill", function()
		push({ goals = ShopSteps.before("speed800"), rebirths = 1 })
		expect(pulses()).toBe(false)
		push(ASKED)
		expect(text()).toBe("Tuck a beast in bed!")
		expect(pulses()).toBe(true)

		push({ training = { speed = 1, at = harness.clock:now(), rate = 5, boostedUntil = 0 } })
		expect(root.Visible).toBe(false)
	end)

	it("sends for another beast who tried and tucked nobody in", function()
		local lead = jest.spyOn(ctx.GoalControls, "leadToAnother")
		push(ASKED)
		press()
		ctx.PanelControls.close()
		for _ = 1, 45 do
			ClientHarness.advance(harness, 1)
		end
		expect(text()).toBe("Go get one more beast!")
		press()
		expect(lead).toHaveBeenCalledTimes(1)

		-- Who trains meanwhile reads of the Speed: from there nobody goes for a beast.
		push({ training = { speed = 1, at = harness.clock:now(), rate = 0, boostedUntil = 0 } })
		expect(text()).toBe("Reach 800 Speed")
		push({}, { "training" })
		expect(text()).toBe("Go get one more beast!")

		push({ pen = { { species = "meadow_rare" }, { species = "meadow_rare" } } })
		expect(text()).toBe("Reach 800 Speed")
	end)
end)
