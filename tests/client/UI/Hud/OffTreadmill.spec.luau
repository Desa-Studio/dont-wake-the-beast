--!strict
-- Tests for OffTreadmill (spec 012, BK): a player who never presses Stop by themselves is told what waits for them off
-- the treadmill, and nothing tells them to go on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BiomePrices = require(ReplicatedStorage.Shared.Config.BiomePrices)
local RebirthRules = require(ReplicatedStorage.Shared.Rules.RebirthRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local EPIC, STRETCH = "Bring home an Epic", "Reach 400 Speed"
local BIOMES = { "Meadow", "Swamp" }
local AT_SPEED, AT_BEAST = ShopSteps.before("speed800"), ShopSteps.before("swampBeast")
-- Right after `speed300`, whose next goal is a trip; and after `upgrades3`, with its first trip done too.
local AFTER_300, AFTER_UPGRADES = ShopSteps.before("upgrades3"), ShopSteps.before("speed1000")

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local watch: Probe.Watch
local line: ClientContext.ScreenHandle
local prompt: ClientContext.ScreenHandle
local card: ClientContext.ScreenHandle
local stop: () -> ()

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	line = require(UI.Hud.GoalLine).build(stage, ctx)
	prompt = require(UI.Hud.TreadmillPrompt).build(stage, ctx)
	card = require(UI.Hud.TrainingGoal).build(stage, ctx)
	stop = require(UI.Motion).start(harness.frame)
	ShopSteps.pushRaw(harness, { plot = 1, biomes = { "Meadow" } })
end)

afterEach(function()
	stop()
	for _, screen in { line, prompt, card } do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- What the server says of who did the goals `done` of those beside the list.
local function tally(done: { string }): unknown
	local big = {}
	for _, id in done do
		big[id] = true
	end
	return { big = big, giant = false, errands = 0, count = 0 }
end

-- Has the player train with `speed` and these `values`.
local function train(speed: number, values: { [string]: unknown })
	local all = table.clone(values)
	all.speed = speed
	all.training = { speed = speed, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
	ShopSteps.pushRaw(harness, all)
end

local function stopTraining()
	ShopSteps.pushRaw(harness, {}, { "training" })
end

-- What the line says, or nothing while it does not show.
local function said(): string
	local root = line.instance :: Frame
	return if root.Visible then Probe.buttonText(root, "GoalButton") else ""
end

-- Whether Stop calls: its scale moves with the loop of Motion.
local function stopCalls(): boolean
	local scale = prompt.instance:FindFirstChild("Pulse")
	assert(scale and scale:IsA("UIScale"), "expected what pulses")
	local most = 1
	for _ = 1, 20 do
		harness.frame:Fire(1 / 20)
		most = math.max(most, scale.Scale)
	end
	return most > 1.01 and Probe.buttonText(prompt.instance, "PromptButton") == "Stop"
end

local function goesOn(): boolean
	return (card.instance :: Frame).Visible
end

local function pressLine()
	Probe.handlers(watch, line.instance, "GoalButton").activate(nil)
end

describe("Who trains with a trip to do", function()
	it("reads the trip, sees Stop call and is not asked for more Speed", function()
		train(305, { goals = AFTER_300 })
		expect({ said(), stopCalls(), goesOn() }).toEqual({ EPIC, true, false })
	end)

	it("is told as soon as they collect what they trained for, though they stay", function()
		train(305, { goals = AFTER_300 - 1, goalTally = tally({ "nap", "rare1" }) })
		expect(said()).toBe("Reach 300 Speed")
		expect(goesOn()).toBe(true)

		ShopSteps.pushRaw(harness, { goals = AFTER_300, goalTally = tally({ "nap", "rare1" }) })
		ClientHarness.advance(harness, 60)
		expect({ said(), stopCalls(), goesOn() }).toEqual({ EPIC, true, false })
	end)

	it("is let go by a press on the line, and led there once they are off", function()
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		train(305, { goals = AFTER_300 })
		pressLine()
		expect(ClientHarness.sentNames(harness)).toEqual({ "TreadmillDismount" })
		expect(lead).never.toHaveBeenCalled()

		stopTraining()
		expect(lead).toHaveBeenCalledTimes(1)
		-- Only for that press.
		train(305, {})
		stopTraining()
		expect(lead).toHaveBeenCalledTimes(1)
	end)

	it("is not led there when the treadmill took too long to let go", function()
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		train(305, { goals = AFTER_300 })
		pressLine()
		harness.clock:advance(10)
		stopTraining()
		expect(lead).never.toHaveBeenCalled()
	end)
end)

describe("Who trains for what they are asked", function()
	it("goes on as before: the line counts the Speed and Stop is still", function()
		train(
			305,
			{ goals = AFTER_UPGRADES, goalTally = tally({ "nap", "rare1", "epic1", "epic2" }) }
		)
		expect({ said(), stopCalls(), goesOn() }).toEqual({ STRETCH, false, true })
	end)

	it("is sent to buy only with the coins for it", function()
		local values =
			{ goals = AFTER_300, goalTally = tally({ "nap", "rare1", "epic1" }), coins = 10 }
		train(305, values)
		expect({ said(), stopCalls(), goesOn() }).toEqual({ "", false, true })

		ShopSteps.pushRaw(harness, { coins = 900 })
		expect({ said(), stopCalls(), goesOn() }).toEqual({ "Buy 3 upgrades", true, false })
	end)
end)

-- What Q1 played with a child who does not get off: the goal is paid while they train on.
describe("Who collects a goal of Speed and stays", function()
	local FOUR = { "nap", "rare1", "epic1", "epic2", "stretch400", "epic3" }

	it("reads the Epic after 300, and no Snorehorn to train for", function()
		local before = { goals = AFTER_300 - 1, goalTally = tally({ "nap", "rare1" }) }
		train(340, before)
		expect(goesOn()).toBe(true)
		ShopSteps.pushRaw(harness, { goals = AFTER_300 })
		expect({ said(), stopCalls(), goesOn() }).toEqual({ EPIC, true, false })
	end)

	it("reads the golden Epic after 500, and no Thundernap to train for", function()
		train(505, { goals = AFTER_UPGRADES, goalTally = tally(FOUR) })
		expect(goesOn()).toBe(true)
		local paid = table.clone(FOUR)
		table.insert(paid, "stretch500")
		ShopSteps.pushRaw(harness, { goalTally = tally(paid) })
		expect({ said(), stopCalls(), goesOn() }).toEqual({ "Get the golden Epic!", true, false })
	end)
end)

describe("Who trains after a rebirth", function()
	it("is told to get off as soon as they collect what they trained for", function()
		train(805, { goals = AT_SPEED, rebirths = 1, biomes = BIOMES })
		expect({ stopCalls(), goesOn() }).toEqual({ false, true })
		ShopSteps.pushRaw(harness, { goals = AT_BEAST })
		local text = said()
		expect(text).never.toBe("")
		expect({ stopCalls(), goesOn() }).toEqual({ true, false })

		-- Who trains on after that wants to: the line still says it, and nothing else calls.
		ClientHarness.advance(harness, 30)
		ClientHarness.advance(harness, 1)
		expect(said()).toBe(text)
		expect({ stopCalls(), goesOn() }).toEqual({ false, true })
	end)

	it(
		"is left to train when they got on with the trip to do, and a press still takes them",
		function()
			ShopSteps.pushRaw(harness, { goals = AT_BEAST, rebirths = 1, biomes = BIOMES })
			train(900, {})
			expect(said()).never.toBe("")
			expect({ stopCalls(), goesOn() }).toEqual({ false, true })
			pressLine()
			expect(ClientHarness.sentNames(harness)).toEqual({ "TreadmillDismount" })
		end
	)

	it("is not told again once they get off and on", function()
		train(805, { goals = AT_SPEED, rebirths = 1, biomes = BIOMES })
		ShopSteps.pushRaw(harness, { goals = AT_BEAST })
		expect(stopCalls()).toBe(true)
		stopTraining()
		train(810, {})
		expect({ stopCalls(), goesOn() }).toEqual({ false, true })
	end)
end)

describe("Who trains after a rebirth, as other goals come and go", function()
	it("is not told again of the one they got on with, once another came and went", function()
		ShopSteps.pushRaw(harness, { goals = AT_BEAST, rebirths = 1, biomes = BIOMES })
		train(900, {})
		local step = assert(RebirthRules.next(1), "expected a rebirth")
		-- With what the next biome costs too, which goes before.
		train(step.Speed, { coins = step.Coins + BiomePrices.Canyon })
		-- The line pulses for that, and Stop waits its turn.
		expect(goesOn()).toBe(false)
		ClientHarness.advance(harness, 25)
		ClientHarness.advance(harness, 1)
		train(900, { coins = 0 })
		expect({ stopCalls(), goesOn() }).toEqual({ false, true })
	end)
end)
