--!strict
-- Tests for what goes before the goals (spec 012, AX): the coins the pen made while the player was away, until they
-- collect them, and the next biome when a rebirth would take the coins that almost open it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local CLIENT = StarterPlayer.StarterPlayerScripts.Client
local AWAY = { coins = 393100, seconds = 7200, isMost = true }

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

-- What waits on the pen: `value` coins now, and none more.
local function pile(value: number): { [string]: number }
	return { value = value, at = harness.clock:now(), rate = 0 }
end

-- The player comes back to `away`, with `value` coins on their pen.
local function comeBack(away: { [string]: unknown }, value: number)
	push({ plot = 1, goals = 8, rebirths = 1, absence = away, uncollected = pile(value) })
end

describe("GoalControls.prize", function()
	it("is what waits on the pen of who was away, until they collect it", function()
		comeBack(AWAY, 395000)
		expect(ctx.GoalControls.prize()).toBe(395000)

		push({ uncollected = pile(0), coins = 397000 })
		expect(ctx.GoalControls.prize()).toBeNil()
		-- What the pen makes from then on is no prize, however much it is.
		push({ uncollected = pile(900000) })
		expect(ctx.GoalControls.prize()).toBeNil()
	end)

	it("is nothing for who was gone a moment, made nothing or is in the tutorial", function()
		comeBack({ coins = 5000, seconds = 60, isMost = false }, 5000)
		expect(ctx.GoalControls.prize()).toBeNil()
		comeBack({ coins = 0, seconds = 7200, isMost = false }, 0)
		expect(ctx.GoalControls.prize()).toBeNil()
		push({ absence = AWAY, uncollected = pile(395000) }, { "goals" })
		expect(ctx.GoalControls.prize()).toBeNil()
	end)

	it("says that it changed as it comes", function()
		push({ plot = 1, goals = 8, uncollected = pile(395000) })
		local changes = 0
		ctx.GoalControls.Changed:Connect(function()
			changes += 1
		end)
		push({ absence = AWAY })
		expect(changes).toBeGreaterThan(0)
	end)
end)

describe("GoalControls.prize before every pass was read", function()
	local PARTIAL = { coins = 75000, seconds = 7200, isMost = true, isPartial = true }
	local WHOLE = { coins = 165000, seconds = 7200, isMost = true }

	it("does not wait for them, and grows with what they add", function()
		comeBack(PARTIAL, 75000)
		expect(ctx.GoalControls.prize()).toBe(75000)

		-- The two in either order: the most the passes multiply by leaves the prize standing.
		push({ absence = WHOLE })
		expect(ctx.GoalControls.prize()).toBe(75000)
		push({ uncollected = pile(165000) })
		expect(ctx.GoalControls.prize()).toBe(165000)
	end)

	it("is over for who collected it before they were read", function()
		comeBack(PARTIAL, 75000)
		push({ uncollected = pile(0), coins = 75000 })

		push({ absence = WHOLE, uncollected = pile(90000) })
		expect(ctx.GoalControls.prize()).toBeNil()
	end)
end)

describe("GoalControls.prize as it is collected", function()
	it("tells of it when the pen is emptied, whatever came before in the message", function()
		comeBack(AWAY, 395000)
		push({ coins = 397000 })
		local told = {}
		ctx.GoalControls.Changed:Connect(function()
			table.insert(told, ctx.GoalControls.prize() or 0)
		end)
		push({ uncollected = pile(0) })
		expect(told[#told]).toBe(0)
	end)

	it("is over for good, though nobody asked before the pen was full again", function()
		comeBack(AWAY, 395000)
		push({ uncollected = pile(0) })
		push({ uncollected = pile(900000) })
		expect(ctx.GoalControls.prize()).toBeNil()
	end)
end)

describe("The arrow and the prize", function()
	local function wait(seconds: number)
		for _ = 1, seconds * 2 do
			harness.clock:advance(0.5)
			harness.frame:Fire(0.5)
		end
	end

	it("leads to the plate by itself, until the coins are collected", function()
		harness.ownPosition = Vector3.new(0, 3, -20)
		comeBack(AWAY, 395000)
		wait(1)
		expect(ctx.TutorialView.isLeading()).toBe(true)
		expect(ctx.TutorialView.isAsked()).toBe(false)
		local Lead = require(CLIENT.Controllers.TutorialView.Lead)
		local plate = WorldLayout.plot(1).plate.center
		local at = assert(Lead.find(ctx, "Plate", {}), "expected the plate")
		expect({ at.X, at.Z }).toEqual({ plate.x, plate.z })

		push({ uncollected = pile(0) })
		wait(1)
		expect(ctx.TutorialView.isLeading()).toBe(false)
	end)

	it("goes after a giant that wakes up, which does not wait", function()
		local Calls = require(CLIENT.Controllers.TutorialView.Calls)
		harness.ownPosition = Vector3.new(0, 3, -20)
		comeBack(AWAY, 395000)
		local calls = Calls.new()
		local plate = WorldLayout.plot(1).plate.center
		local before = assert(Calls.step(calls, ctx, 1), "expected the plate")
		expect({ before.X, before.Z }).toEqual({ plate.x, plate.z })

		GiantSteps.push(harness)
		local light = GiantSteps.light()
		local after = assert(Calls.step(calls, ctx, 1), "expected the giant")
		expect({ after.X, after.Z }).toEqual({ light.X, light.Z })
	end)

	it("lets go of who does something else for a while", function()
		harness.ownPosition = Vector3.new(0, 3, -20)
		comeBack(AWAY, 395000)
		wait(70)
		expect(ctx.TutorialView.isLeading()).toBe(false)
		-- The line still says it, and a press leads again.
		ctx.GoalControls.leadToPrize()
		wait(1)
		expect(ctx.TutorialView.isAsked()).toBe(true)
	end)
end)

describe("GoalControls.biomeFirst", function()
	local READY = { goals = 11, rebirths = 1, speed = 9000, biomes = { "Meadow", "Swamp" } }

	local function first(coins: number): string
		push(READY)
		push({ coins = coins })
		local view = ctx.GoalControls.biomeFirst()
		return if view then `{view.goal.Id} {view.have}/{view.need}` else "none"
	end

	it("is the next biome when the coins of who can rebirth are near its price", function()
		expect(first(200000)).toBe("none")
		expect(first(600000)).toBe("canyon 600000/750000")
		expect(first(800000)).toBe("canyon 750000/750000")
	end)

	it("is nothing for who cannot rebirth, or has every biome open", function()
		push(READY)
		push({ coins = 678800, speed = 100 })
		expect(ctx.GoalControls.biomeFirst()).toBeNil()
		push({ speed = 9000, biomes = { "Meadow", "Swamp", "Canyon", "Frost", "Volcano" } })
		expect(ctx.GoalControls.biomeFirst()).toBeNil()
	end)
end)
