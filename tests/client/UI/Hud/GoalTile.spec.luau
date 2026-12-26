--!strict
-- Tests for the goal out in a biome with a phone (spec 011, AA): a tile beside the menu, so that nothing covers
-- the horizon, where the beasts are; whole while there is something to claim and while it is new.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local Goals = require(ReplicatedStorage.Shared.Config.Goals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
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
local PHONE, TABLET = Vector2.new(800, 350), Vector2.new(1050, 727)
local MEADOW = Vector3.new(0, 3, -WorldLayout.biome("Meadow").start - 100)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
-- Every big goal done but that of helping, which comes and goes.
local ONLY_HELP = { big = {} :: { [string]: boolean }, giant = false, errands = 0, count = 0 }
for _, goal in Goals.Big do
	ONLY_HELP.big[goal.Id] = goal.Id ~= "help" or nil
end
-- A first nap is behind them: it would be asked for before the rest of the list.
local NAPPED = tripsDone({ "nap" })

local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	ShopSteps.pushRaw(harness, { goalTally = tripsDone() })
	stage = Stage.mount()
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown })
	ShopSteps.pushRaw(harness, values)
end

-- The line of goals on a layer of `size`, for a player at `place` with `values`.
local function mount(size: Vector2, place: Vector3, values: { [string]: unknown })
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	harness.ownPosition = place
	push(values)
	screen = require(UI.Hud.GoalLine).build(layer, ctx)
	ClientHarness.advance(harness, 0.3)
end

local function walkTo(place: Vector3)
	harness.ownPosition = place
	ClientHarness.advance(harness, 0.3)
end

-- What shows of the goal: "whole", "tile" with what it says, or "nothing".
local function shows(): string
	local tile = stage:FindFirstChild("GoalTile", true)
	local isTile = tile ~= nil and (tile :: GuiObject).Visible
	local isWhole = (screen.instance :: GuiObject).Visible
	if isTile then
		local text = Probe.buttonText(tile :: Instance, "GoalTileButton")
		return if isWhole then "both" else `tile {text}`
	end
	return if isWhole then "whole" else "nothing"
end

describe("The goal of a phone out in a biome", function()
	it("folds beside the menu there and is whole at the plaza", function()
		mount(PHONE, Steps.home, { plot = 1, goals = 0, pen = Steps.pen(1) })
		expect(shows()).toBe("whole")
		walkTo(MEADOW)
		expect(shows()).toBe("tile 1/5")
		walkTo(Vector3.new(0, 3, -20))
		expect(shows()).toBe("whole")
	end)

	it("says a large count as a share, and what has none by its name", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 1, speed = 150 })
		expect(shows()).toBe("tile 50%")
		push({ goals = 4 })
		ClientHarness.advance(harness, 6)
		expect(shows()).toBe("tile Goal")
	end)

	it("is whole while there is something to claim, and while it is new", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0, pen = Steps.pen(5) })
		expect(shows()).toBe("whole")
		push({ goals = 2, goalTally = NAPPED })
		expect(shows()).toBe("whole")
		ClientHarness.advance(harness, 6)
		expect(shows()).toBe("tile 0/3")
	end)

	it("goes away with a beast in the arms", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0 })
		ShopSteps.carry(harness, 1)
		expect(shows()).toBe("nothing")
	end)

	it("shows nothing while a golden beast waits, though the steps are done", function()
		local tutorial = { step = 6, goal = "golden" }
		mount(PHONE, MEADOW, { plot = 1, goals = 0, tutorial = tutorial })
		expect(shows()).toBe("nothing")
	end)

	it("says the goal and leads there with a press", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0 })
		local lead = jest.spyOn(ctx.GoalControls, "lead")
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		Probe.handlers(watch, stage, "GoalTileButton").activate(nil)
		expect(lead).toHaveBeenCalledTimes(1)
		expect(show).toHaveBeenCalledWith("Bring home 5 beasts", "good")
	end)
end)

describe("The goal of a phone that turns or waits", function()
	it("folds that the player can rebirth too: there is nothing to claim", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 2, speed = 2000, coins = 20000 })
		expect(shows()).toBe("tile Ready!")
		walkTo(Steps.home)
		expect(shows()).toBe("whole")
	end)

	it("stays whole while the server pays", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0, pen = Steps.pen(5) })
		jest.spyOn(ctx.GoalControls, "isClaiming").mockReturnValue(true)
		push({ pen = Steps.pen(6) })
		ClientHarness.advance(harness, 6)
		expect(shows()).toBe("whole")
	end)

	it("counts as new only from when the player can read it", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0, pen = Steps.pen(5) })
		ctx.PanelControls.open("Shop")
		push({ goals = 2, goalTally = NAPPED })
		ClientHarness.advance(harness, 6)
		ctx.PanelControls.close()
		expect(shows()).toBe("whole")
		ClientHarness.advance(harness, 6)
		expect(shows()).toBe("tile 0/3")
	end)

	it("is whole again on a screen that grows, and folds back", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0 })
		local layer = (screen.instance :: Frame).Parent :: Frame
		layer.Size = UDim2.fromOffset(TABLET.X, TABLET.Y)
		task.wait()
		expect(shows()).toBe("whole")
		layer.Size = UDim2.fromOffset(PHONE.X, PHONE.Y)
		task.wait()
		expect(shows()).toBe("tile 0/5")
	end)

	it("looks for the goal only when something may have changed", function()
		mount(PHONE, MEADOW, { plot = 1, goals = 0, pen = Steps.pen(5) })
		ShopSteps.carry(harness, 1)
		local view = jest.spyOn(ctx.GoalControls, "view")
		ClientHarness.advance(harness, 0.3)
		ClientHarness.advance(harness, 0.3)
		expect(view).never.toHaveBeenCalled()
	end)
end)

describe("The goals of a phone that come and go", function()
	it("stay folded once each was read, and open for a new one", function()
		local HelpCalls = require(UI.World.HelpCalls)
		mount(PHONE, MEADOW, { plot = 1, goals = 13, goalTally = ONLY_HELP })
		expect(shows()).toBe("tile 0/5")
		HelpCalls.set(true)
		expect(shows()).toBe("whole")
		ClientHarness.advance(harness, 6)
		expect(shows()).toBe("tile Goal")

		HelpCalls.set(false)
		expect(shows()).toBe("tile 0/5")
		HelpCalls.set(true)
		expect(shows()).toBe("tile Goal")
	end)

	it(
		"spend the time of a first nap folded out in a biome too, and not behind a window",
		function()
			local function wait(seconds: number)
				for _ = 1, seconds do
					ClientHarness.advance(harness, 1)
				end
			end
			local function goal(): string
				return assert(ctx.GoalControls.view(), "expected a goal").goal.Id
			end
			push({ goalTally = { big = {}, giant = false, errands = 0, count = 0 } })
			mount(PHONE, MEADOW, { plot = 1, goals = 1, pen = { { species = "meadow_rare" } } })
			ctx.PanelControls.open("Shop")
			wait(Goals.NapSeconds + 20)
			ctx.PanelControls.close()
			expect(goal()).toBe("nap")

			wait(Goals.NapSeconds - 5)
			expect(shows()).toBe("tile Goal")
			expect(goal()).toBe("nap")
			wait(10)
			expect(goal()).toBe("rare1")
		end
	)
end)

describe("The goal on a bigger screen", function()
	it("stays whole out in a biome", function()
		mount(TABLET, MEADOW, { plot = 1, goals = 0 })
		expect(shows()).toBe("whole")
	end)
end)

local BIOMES = { "Meadow", "Swamp" }
local AT_SPEED, AT_BEAST = ShopSteps.before("speed800"), ShopSteps.before("swampBeast")

-- Has a player who did `rebirths` train, with the goals up to `goals` done.
local function train(size: Vector2, goals: number, rebirths: number)
	mount(size, Steps.treadmill, { plot = 1, goals = goals, rebirths = rebirths, biomes = BIOMES })
	local training = { speed = 900, at = harness.clock:now(), rate = 5, boostedUntil = 0 }
	push({ speed = 900, training = training })
	ClientHarness.advance(harness, 0.3)
end

describe("The goal of a phone whose player trains on", function()
	it("folds once it called for a while, and a press still takes them off and leads", function()
		train(PHONE, AT_SPEED, 1)
		push({ goals = AT_BEAST })
		ClientHarness.advance(harness, 15)
		ClientHarness.advance(harness, 0.3)
		expect(shows()).toBe("whole")
		ClientHarness.advance(harness, 10)
		expect(shows()).toBe("tile Goal")

		local lead = jest.spyOn(ctx.GoalControls, "lead")
		Probe.handlers(watch, stage, "GoalTileButton").activate(nil)
		expect(ClientHarness.sentNames(harness)).toEqual({ "TreadmillDismount" })
		ShopSteps.pushRaw(harness, {}, { "training" })
		expect(lead).toHaveBeenCalledTimes(1)
		ClientHarness.advance(harness, 0.3)
		expect(shows()).toBe("whole")
	end)

	it("folds at once for who got on with it to do", function()
		train(PHONE, AT_BEAST, 1)
		expect(shows()).toBe("tile Goal")
	end)

	it("stays whole before the first rebirth and where there is room for it", function()
		train(PHONE, ShopSteps.before("epic"), 0)
		ClientHarness.advance(harness, 60)
		expect(shows()).toBe("whole")
		screen.destroy()
		train(TABLET, AT_BEAST, 1)
		expect(shows()).toBe("whole")
	end)
end)

describe("What the goal of a phone costs", function()
	it("works the goal out once each time it is asked whether it folds", function()
		train(PHONE, AT_BEAST, 1)
		-- What the goals count of the player asks this once.
		local asked = jest.spyOn(require(UI.World.HelpCalls), "isCalled")
		expect(require(UI.Hud.Moment).folds(ctx, stage:FindFirstChildWhichIsA("Frame") :: Frame)).toBe(
			true
		)
		expect(asked).toHaveBeenCalledTimes(1)
	end)
end)
