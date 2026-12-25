--!strict
-- Tests for the arrow of who asked for the way, and of what calls the player by itself: a giant and the first
-- visit of the night peddler (R011-AK).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local MEADOW = -WorldLayout.biome("Meadow").start
local EPIC = { species = "meadow_epic" }
-- How far in the Epic of the specs sleeps, and who carries it off.
local DEEP, SOMEBODY = MEADOW - 350, 77

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local taken: number

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	taken = 0
	ctx.TutorialView.Taken:Connect(function()
		taken += 1
	end)
	harness.ownPosition = Vector3.new(0, 3, MEADOW + 40)
	ShopSteps.pushRaw(harness, { biomes = { "Meadow" } })
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Lets `seconds` go by, in steps as long as a look of the arrow.
local function wait(seconds: number)
	for _ = 1, math.ceil(seconds * 2) do
		harness.frame:Fire(0.5)
	end
end

local function arrow(): Model?
	return harness.viewRoot:FindFirstChild("TutorialArrow", true) :: Model?
end

local function tip(): Vector3
	return assert(arrow(), "expected the arrow"):GetPivot().Position
end

-- An Epic that sleeps deep in Meadow, `x` studs from its middle.
local function epicAt(x: number): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(x, 2, DEEP) - harness.here)
	model:SetAttribute("Species", EPIC.species)
	task.wait()
	return model
end

local function takeAway(model: Model, carrier: number)
	model:SetAttribute("Carrier", carrier)
	model:SetAttribute("State", "Carried")
end

describe("TutorialView.leadTo a beast by its name", function()
	it("goes on for two minutes, which is enough for the farthest one", function()
		epicAt(10)
		ctx.TutorialView.leadTo("Beast", EPIC)
		wait(110)
		expect(tip().X).toBeCloseTo(10, 1)
		wait(12)
		expect(arrow()).toBeNil()
	end)

	it("goes on as long for an Epic that a goal asks for", function()
		epicAt(10)
		ctx.TutorialView.leadTo("Beast", { isEpic = true })
		wait(110)
		expect(arrow()).never.toBeNil()
	end)

	it("ends once the player is there", function()
		epicAt(10)
		ctx.TutorialView.leadTo("Beast", EPIC)
		wait(1)
		harness.ownPosition = Vector3.new(10, 3, DEEP + 4)
		wait(1)
		expect(ctx.TutorialView.isLeading()).toBe(false)
		harness.ownPosition = Vector3.new(0, 3, MEADOW + 40)
		wait(1)
		expect(arrow()).toBeNil()
		expect(taken).toBe(0)
	end)
end)

describe("TutorialView.leadTo a beast that is not there any more", function()
	it("says once that somebody else took it, and ends", function()
		local epic = epicAt(10)
		ctx.TutorialView.leadTo("Beast", EPIC)
		wait(1)
		takeAway(epic, SOMEBODY)
		wait(2)
		expect(taken).toBe(1)
		expect(ctx.TutorialView.isLeading()).toBe(false)
		expect(arrow()).toBeNil()
	end)

	it("goes on to another one of the same, if there is any", function()
		local epic = epicAt(10)
		ctx.TutorialView.leadTo("Beast", EPIC)
		wait(1)
		epicAt(-30)
		takeAway(epic, SOMEBODY)
		wait(5)
		expect(tip().X).toBeCloseTo(-30, 1)
	end)

	it("does not say it of the one the player took", function()
		local epic = epicAt(10)
		ctx.TutorialView.leadTo("Beast", EPIC)
		wait(1)
		takeAway(epic, harness.userId)
		wait(1)
		expect(taken).toBe(0)
	end)
end)

describe("TutorialView and a giant that wakes up", function()
	local function comeNear()
		harness.ownPosition = GiantSteps.light() + Vector3.new(40, 0, 60)
	end

	it("leads there by itself, until the player is there", function()
		comeNear()
		GiantSteps.push(harness)
		wait(3)
		expect(ctx.TutorialView.isLeading()).toBe(true)
		expect(arrow()).never.toBeNil()
		harness.ownPosition = GiantSteps.light()
		wait(1)
		expect(arrow()).toBeNil()
	end)

	it(
		"leaves alone who carries a beast, who asked for another way and who would be late",
		function()
			comeNear()
			ShopSteps.carry(harness, 1)
			GiantSteps.push(harness)
			wait(1)
			expect(arrow()).toBeNil()

			ShopSteps.pushRaw(harness, { trip = {} })
			epicAt(10)
			ctx.TutorialView.leadTo("Beast", EPIC)
			wait(5)
			expect(tip().X).toBeCloseTo(10, 1)
		end
	)

	it("sends nobody who would be late", function()
		harness.ownPosition = GiantSteps.light() + Vector3.new(0, 0, -900)
		GiantSteps.push(harness)
		wait(1)
		expect(ctx.TutorialView.isLeading()).toBe(false)
		expect(arrow()).toBeNil()
	end)
end)

describe("TutorialView and the night peddler", function()
	local CIRCLE = Config.At + Config.Circle

	-- Has him sell to a player who `isNew` to him or not.
	local function open(isNew: boolean)
		local moment = PeddlerScene.moment(harness)
		PeddlerScene.goTo(harness, moment.opensAt + 1)
		local offers = PeddlerScene.offers
		ShopSteps.pushRaw(harness, {
			peddler = { visit = moment.visit, offers = offers, isNew = isNew },
		})
	end

	it("leads to him the first time, and no more once the player was there", function()
		open(true)
		wait(5)
		expect(tip().X).toBeCloseTo(CIRCLE.X, 1)
		expect(tip().Z).toBeCloseTo(CIRCLE.Y, 1)
		harness.ownPosition = Vector3.new(CIRCLE.X, 3, CIRCLE.Y)
		wait(1)
		harness.ownPosition = Vector3.new(0, 3, MEADOW + 40)
		wait(1)
		expect(arrow()).toBeNil()
	end)

	it("lets go of who does not want to, after a minute", function()
		open(true)
		wait(55)
		expect(arrow()).never.toBeNil()
		wait(8)
		expect(arrow()).toBeNil()
	end)

	it("does not lead who already bought from him, nor who still learns the game", function()
		open(false)
		wait(1)
		expect(arrow()).toBeNil()
		ShopSteps.pushRaw(harness, { tutorial = { step = 3, goal = "collect" } })
		open(true)
		wait(1)
		expect(arrow()).toBeNil()
	end)
end)
