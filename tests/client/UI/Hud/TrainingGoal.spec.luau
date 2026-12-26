--!strict
-- Tests for TrainingGoal (J3-T1 of spec 007): what the player trains for, over the Stop button: the next
-- beast that turns Easy, how much Speed is left and, once there, the way to it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local Format = require(ReplicatedStorage.Shared.Infra.Format)
local BeastRegistry = require(ReplicatedStorage.Shared.Rules.BeastRegistry)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local TrainRules = require(ReplicatedStorage.Shared.Rules.TrainRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
local PLOT = 4
local RATE = 5
local TURNS = require(UI.Theme).Hud.Training.Turns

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
	stage = Stage.mount()
	screen = require(UI.Hud.TrainingGoal).build(stage, ctx)
	root = screen.instance :: Frame
	ShopSteps.pushRaw(harness, { plot = PLOT, biomes = { "Meadow" } })
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The Speed that has `species` Easy for a player without upgrades, with their cart or without it, from
-- plot `plot` or their own.
local function needOf(species: string, inCart: boolean?, plot: number?): number
	local haul: HaulRules.Haul = {
		home = WorldLayout.plot(plot or PLOT).delivery.center,
		speed = 0,
		inCart = inCart == true,
		riders = {},
		calms = 0,
		cage = 0,
		softGrip = 0,
		suspension = 0,
	}
	return assert(TrainRules.needFor(haul, species), "expected a Speed")
end

local SNOREHORN = needOf("meadow_rare")

-- Has the player train with `speed`, which the server has just credited.
local function train(speed: number)
	local training = { speed = speed, at = harness.clock:now(), rate = RATE, boostedUntil = 0 }
	ShopSteps.pushRaw(harness, { speed = speed, training = training })
end

local function stopTraining()
	ShopSteps.pushRaw(harness, {}, { "training" })
end

-- How much of the bar is full.
local function filled(): number
	local fill = root:FindFirstChild("Fill", true)
	assert(fill and fill:IsA("Frame"), "expected the fill of the bar")
	return fill.Size.X.Scale
end

-- Whether the button that leads to the beast shows.
local function offers(): boolean
	return Probe.shows(root, "Go get it!")
end

describe("TrainingGoal", function()
	it("shows only while the player trains", function()
		expect(root.Visible).toBe(false)
		train(0)
		expect(root.Visible).toBe(true)
		stopTraining()
		expect(root.Visible).toBe(false)
	end)

	it("names the next beast that turns Easy, with half a bar half the way there", function()
		local half = math.floor(SNOREHORN / 2)
		train(half)
		expect(Probe.shows(root, "Snorehorn")).toBe(true)
		expect(Probe.shows(root, "Easy")).toBe(true)
		expect(Probe.shows(root, `{SNOREHORN - half} to go`)).toBe(true)
		expect(filled()).toBeCloseTo(half / SNOREHORN, 3)
		expect(offers()).toBe(false)
	end)

	it("counts on between two credits of the server", function()
		train(0)
		ClientHarness.advance(harness, 4)
		expect(Probe.shows(root, `{SNOREHORN - 4 * RATE} to go`)).toBe(true)
	end)

	it("leaves the tutorial and the windows alone", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 4, goal = "train" } })
		train(0)
		expect(root.Visible).toBe(false)
		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		expect(root.Visible).toBe(true)

		ctx.PanelControls.open("Shop")
		expect(root.Visible).toBe(false)
		ctx.PanelControls.close()
		expect(root.Visible).toBe(true)
	end)

	it("is the next rebirth when that is nearer", function()
		train(needOf("meadow_epic"))
		expect(Probe.shows(root, "Next rebirth")).toBe(true)
		expect(Probe.shows(root, "Easy")).toBe(false)
		local left = Rebirth.Steps[1].Speed - needOf("meadow_epic")
		expect(Probe.shows(root, `{left} to go`)).toBe(true)
	end)
end)

-- Whether the card shows the rebirth now, and not the beast.
local function showsRebirth(): boolean
	local isRebirth = Probe.shows(root, "Next rebirth")
	expect(Probe.shows(root, "Easy")).toBe(not isRebirth)
	return isRebirth
end

describe("TrainingGoal and the next rebirth, far from the next beast", function()
	local LEFT = `{Format.thousands(Rebirth.Steps[1].Speed)} to go`

	it("take turns, the beast first and for longer", function()
		-- A rate of almost nothing: the beast stays as far as it was.
		local training = { speed = 0, at = harness.clock:now(), rate = 0.001, boostedUntil = 0 }
		ShopSteps.pushRaw(harness, { speed = 0, training = training })
		for _ = 1, 2 do
			expect(showsRebirth()).toBe(false)
			ClientHarness.advance(harness, TURNS.Beast - 0.5)
			expect(showsRebirth()).toBe(false)
			ClientHarness.advance(harness, 1)
			expect(showsRebirth()).toBe(true)
			expect(Probe.shows(root, LEFT)).toBe(true)
			ClientHarness.advance(harness, TURNS.Rebirth - 0.5)
		end
		expect(TURNS.Beast).toBeGreaterThan(TURNS.Rebirth)
	end)

	it("leaves the card to a beast that is near", function()
		train(SNOREHORN - math.floor(TURNS.FarSeconds * RATE))
		for _ = 1, TURNS.Beast + TURNS.Rebirth do
			ClientHarness.advance(harness, 1)
			expect(showsRebirth()).toBe(false)
		end
	end)

	it("says nothing of a rebirth whose Speed is there, nor after the last", function()
		ShopSteps.pushRaw(harness, { biomes = WorldLayout.biomes() })
		train(Rebirth.Steps[1].Speed)
		ClientHarness.advance(harness, TURNS.Beast + 0.5)
		expect(Probe.shows(root, "Next rebirth")).toBe(false)
		ShopSteps.pushRaw(harness, { rebirths = #Rebirth.Steps })
		train(0)
		ClientHarness.advance(harness, TURNS.Beast + 0.5)
		expect(Probe.shows(root, "Next rebirth")).toBe(false)
	end)
end)

describe("TrainingGoal and whose turn it is", function()
	it("counts how near a beast is with the Energy Drink", function()
		local now = harness.clock:now()
		-- Twice as fast, it is as near as one at half the way.
		local speed = SNOREHORN - math.floor(1.8 * TURNS.FarSeconds * RATE)
		local training = { speed = speed, at = now, rate = RATE, boostedUntil = now + 300 }
		ShopSteps.pushRaw(harness, { speed = speed, training = training })
		ClientHarness.advance(harness, TURNS.Beast + 0.5)
		expect(showsRebirth()).toBe(false)
	end)

	it("hops as it passes the turn, and not for who gets on again", function()
		local pop = root:FindFirstChildWhichIsA("UIScale", true) :: UIScale
		train(0)
		pop.Scale = 1
		ClientHarness.advance(harness, TURNS.Beast + 0.5)
		expect(showsRebirth()).toBe(true)
		expect(pop.Scale).toBeLessThan(1)
		stopTraining()
		pop.Scale = 1
		train(0)
		expect(showsRebirth()).toBe(false)
		expect(pop.Scale).toBe(1)
	end)
end)

describe("TrainingGoal for a player with a cart", function()
	local FOUR = { "Meadow", "Swamp", "Canyon", "Frost" }
	local SPEED = 20000

	-- Has the player train with their cart parked: waiting for them, or left there.
	local function trainBeside(isResting: boolean, speed: number)
		local cage = { value = 100, at = 1000, rate = 0 }
		local cart = { index = 1, slots = 2, mode = "parked", cage = cage, cageMax = 100 }
		local waiting = table.clone(cart) :: { [string]: unknown }
		waiting.isResting = isResting
		ShopSteps.pushRaw(harness, { biomes = FOUR, cart = waiting })
		train(speed)
	end

	it("counts with the one that waits for them, as the marks do once they leave", function()
		-- Almost there, whatever it weighs: without the cart it would be another one.
		local left = 100
		trainBeside(true, needOf("frost_epic", true) - left)
		expect(Probe.shows(root, BeastRegistry.get("frost_epic").name)).toBe(true)
		expect(Probe.shows(root, `{left} to go`)).toBe(true)
	end)

	it("counts without the one they left parked", function()
		trainBeside(false, SPEED)
		local left = needOf("canyon_rare") - SPEED
		expect(Probe.shows(root, BeastRegistry.get("canyon_rare").name)).toBe(true)
		expect(Probe.shows(root, `{Format.thousands(left)} to go`)).toBe(true)
	end)
end)

describe("TrainingGoal and what each species needs", function()
	local mark: any

	beforeEach(function()
		ShopSteps.pushRaw(harness, { biomes = WorldLayout.biomes() })
		train(0)
		mark = jest.spyOn(require(ReplicatedStorage.Shared.Rules.HaulRules), "mark")
	end)

	it("works it out once, however long they train", function()
		for second = 1, 5 do
			train(second * RATE)
			ClientHarness.advance(harness, 1)
		end
		stopTraining()
		train(6 * RATE)
		expect(mark).never.toHaveBeenCalled()
	end)

	it("works it out again for another plot", function()
		ShopSteps.pushRaw(harness, { plot = 1 })
		train(1)
		expect(mark).toHaveBeenCalled()
		expect(Probe.shows(root, `{needOf("meadow_rare", false, 1) - 1} to go`)).toBe(true)
	end)

	it("works it out again with the cart", function()
		local cage = { value = 100, at = 1000, rate = 0 }
		local cart = { index = 1, slots = 2, mode = "out", cage = cage, cageMax = 100 }
		ShopSteps.pushRaw(harness, { cart = cart })
		train(1)
		expect(mark).toHaveBeenCalled()
		expect(Probe.shows(root, `{needOf("meadow_rare", true) - 1} to go`)).toBe(true)
	end)
end)

describe("TrainingGoal once there", function()
	it("offers the beast only with the Speed the server credited", function()
		train(SNOREHORN - 1)
		ClientHarness.advance(harness, 1)
		-- By the clock it is there; the mark over the beast still says Risky.
		expect(offers()).toBe(false)
		expect(Probe.shows(root, "1 to go")).toBe(true)

		train(SNOREHORN)
		expect(offers()).toBe(true)
		expect(Probe.shows(root, "Snorehorn")).toBe(false)
	end)

	it("goes on with the next beast for who stays", function()
		train(0)
		train(SNOREHORN)
		ClientHarness.advance(harness, require(UI.Theme).Hud.Training.OfferSeconds + 0.1)
		train(SNOREHORN + 50)
		expect(offers()).toBe(false)
		expect(Probe.shows(root, "Thundernap")).toBe(true)
	end)

	it("takes the player off the treadmill and then leads them to that beast", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		train(0)
		train(SNOREHORN)
		Probe.handlers(watch, root, "GetItButton").activate(nil)
		expect(ClientHarness.sentNames(harness)).toEqual({ "TreadmillDismount" })
		expect(leadTo).never.toHaveBeenCalled()

		stopTraining()
		expect(leadTo).toHaveBeenCalledWith("Beast", { species = "meadow_rare" })
	end)

	it("leads nobody who got off by themselves", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		train(0)
		train(SNOREHORN)
		stopTraining()
		expect(leadTo).never.toHaveBeenCalled()
		train(SNOREHORN)
		expect(offers()).toBe(false)
	end)
end)

describe("TrainingGoal and the goal of the line", function()
	local TALLY = { big = { nap = true }, giant = false, errands = 0, count = 0 }
	local AT = { x = 30, z = -200 }

	it("offers no other beast while the goal is on the treadmill", function()
		local goals = ShopSteps.before("speed1000")
		ShopSteps.pushRaw(harness, { goals = goals, goalTally = tripsDone({ "nap" }) })
		train(0)
		train(SNOREHORN)
		expect(offers()).toBe(false)
		expect(Probe.shows(root, "Thundernap")).toBe(true)
	end)

	it("leads to the beast of the goal, and not to the one that turned Easy", function()
		local leadTo = jest.spyOn(ctx.TutorialView, "leadTo")
		train(0)
		train(SNOREHORN)
		expect(offers()).toBe(true)
		Probe.handlers(watch, root, "GetItButton").activate(nil)
		-- A trip is the goal by the time they are off.
		local goals = ShopSteps.before("upgrades3")
		ShopSteps.pushRaw(
			harness,
			{ goals = goals, goalTally = TALLY, goalBeast = AT },
			{ "training" }
		)
		expect(leadTo).toHaveBeenCalledTimes(1)
		local place, wanted = leadTo.mock.calls[1][1], leadTo.mock.calls[1][2] :: any
		expect({ place, wanted.spot }).toEqual({ "Beast", AT })
	end)
end)
