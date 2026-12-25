--!strict
-- Tests for Danger, DangerEdge and DangerOrder: what the screen says while a beast is about to wake up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local BeastLook = require(ReplicatedStorage.Shared.Config.BeastLook)
local Config = require(ReplicatedStorage.Shared.Config.Danger)
local HaulRules = require(ReplicatedStorage.Shared.Rules.HaulRules)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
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
local CALM, RUN, OUT = "Stop! Press Calm!", "Run home!", "Out of Calm! Run home!"
-- What the bar loses each second.
local RATE = 5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local OwnHaul: any
local edge: ClientContext.ScreenHandle
local order: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	OwnHaul = require(UI.OwnHaul)
	edge = require(UI.Hud.DangerEdge).build(stage, ctx)
	order = require(UI.Hud.DangerOrder).build(stage, ctx)
end)

afterEach(function()
	edge.destroy()
	order.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Has the player carry a beast that wakes up in `seconds`, with `charges` of Calm.
local function carry(seconds: number, charges: number)
	local now = harness.clock:now()
	local beast =
		{ id = "b1", species = "meadow_common", value = seconds * RATE, at = now, rate = RATE }
	ShopSteps.pushRaw(harness, { trip = { beast }, calmCharges = charges })
	ClientHarness.advance(harness, 0)
end

local function says(text: string): boolean
	return (order.instance :: Frame).Visible and Probe.shows(order.instance, text)
end

local function isRed(): boolean
	return (edge.instance :: Frame).Visible
end

describe("Danger and the help of another player", function()
	it("is silent while somebody calms the beast, and comes back if they stop", function()
		carry(3, 0)
		expect(says(OUT)).toBe(true)
		ShopSteps.pushRaw(harness, { helper = { name = "Kid2", endsAt = harness.clock:now() + 2 } })
		ClientHarness.advance(harness, 0)
		expect(says(OUT)).toBe(false)
		expect(Stage.waitFor(function()
			return not isRed()
		end)).toBe(true)
		ShopSteps.pushRaw(harness, {}, { "helper" })
		ClientHarness.advance(harness, 0)
		expect(says(OUT)).toBe(true)
	end)
end)

describe("Danger", function()
	it("comes only when the beast is about to wake up", function()
		carry(Config.Seconds + 2, 1)
		expect(isRed()).toBe(false)
		expect(says(CALM)).toBe(false)

		harness.clock:advance(2.5)
		ClientHarness.check(harness)
		expect(isRed()).toBe(true)
		expect(says(CALM)).toBe(true)
	end)

	it("sends home who has no Calm left and says why, and nobody who is there", function()
		carry(2, 0)
		expect(says(OUT)).toBe(true)

		Steps.push(harness, { plot = 1 })
		harness.ownPosition = Steps.home
		ClientHarness.check(harness)
		expect(says(OUT)).toBe(false)
		expect(Stage.waitFor(function()
			return not isRed()
		end)).toBe(true)
	end)

	it("goes with the beast", function()
		carry(2, 1)
		ShopSteps.pushRaw(harness, { trip = {} })

		expect(says(CALM)).toBe(false)
		expect(Stage.waitFor(function()
			return not isRed()
		end)).toBe(true)
	end)
end)

-- What a beast of Meadow loses each second, and a place right before its potholes on the way home and one past them.
local DRAIN = 2.4
local rows = SpawnRules.potholeRows("Meadow")
local BEFORE = Vector3.new(0, 3, rows[#rows] - 3)
local PAST = Vector3.new(0, 3, rows[1] + 3)

-- Has the player at `place` carry a beast whose bar holds `value` and loses `rate` each second.
local function hold(place: Vector3, value: number, charges: number, rate: number)
	harness.ownPosition = place
	local now = harness.clock:now()
	local beast = { id = "b1", species = "meadow_common", value = value, at = now, rate = rate }
	ShopSteps.pushRaw(harness, { trip = { beast }, calmCharges = charges, plot = 1 })
	ClientHarness.advance(harness, 0)
end

describe("Danger before the potholes", function()
	it("comes sooner with potholes ahead than past them", function()
		hold(PAST, 35, 1, DRAIN)
		expect(says(CALM)).toBe(false)
		hold(BEFORE, 35, 1, DRAIN)
		expect(says(CALM)).toBe(true)
	end)

	it("lets who has more than half a bar go on, however fast they run", function()
		ShopSteps.pushRaw(harness, { speed = 1e6 })
		ctx.Input.ActionBegan:Fire("Sprint")
		hold(BEFORE, 60, 1, DRAIN)
		expect(says(CALM)).toBe(false)
		hold(BEFORE, 45, 1, DRAIN)
		expect(says(CALM)).toBe(true)
	end)

	it("asks for no Calm from who has none left, and nothing sooner", function()
		hold(BEFORE, 35, 0, DRAIN)
		expect(isRed()).toBe(false)
		hold(BEFORE, 10, 0, DRAIN)
		expect(says(CALM)).toBe(false)
		expect(says(OUT)).toBe(true)
	end)

	it("is silent at night, when no pothole wakes a beast up", function()
		hold(BEFORE, 20, 1, 0)
		expect(isRed()).toBe(false)
		expect(says(CALM)).toBe(false)
	end)

	it("lets who runs from a mother run, as her bumps count for less", function()
		local guard: any = ctx.GuardView
		guard.behind = function(): number
			return 1
		end
		hold(BEFORE, 35, 1, DRAIN)
		expect(says(CALM)).toBe(false)
	end)
end)

describe("Danger once it was told", function()
	it("stays while who obeys lets go of Sprint, and goes with the Calm", function()
		ctx.Input.ActionBegan:Fire("Sprint")
		hold(BEFORE, 45, 1, DRAIN)
		expect(says(CALM)).toBe(true)
		ctx.Input.ActionEnded:Fire("Sprint")
		harness.ownPosition = PAST
		harness.clock:advance(1)
		ClientHarness.check(harness)
		expect(says(CALM)).toBe(true)

		ShopSteps.pushRaw(harness, { calm = { endsAt = harness.clock:now() + 2 } })
		expect(says(CALM)).toBe(false)
		ShopSteps.pushRaw(harness, {}, { "calm" })
		ClientHarness.check(harness)
		expect(says(CALM)).toBe(false)
	end)

	it("goes when there was time to obey and nothing is ahead", function()
		hold(BEFORE, 35, 1, DRAIN)
		harness.ownPosition = PAST
		for _ = 1, 5 do
			harness.clock:advance(1)
			ClientHarness.check(harness)
		end
		expect(says(CALM)).toBe(false)
	end)

	it("does not come sooner on the first trip, whose beast cannot wake up", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 2, goal = "deliver" } })
		hold(BEFORE, 35, 1, DRAIN)
		expect(says(CALM)).toBe(false)
	end)
end)

local ZONE = WorldLayout.plot(1).delivery
local EDGE = ZONE.center.z - ZONE.size.z / 2

-- Has the player walk for a moment, `aside` studs of it to a side, and be `seconds` from their delivery zone,
-- with a beast whose bar lasts for `left`, and `charges` of Calm.
local function near(seconds: number, left: number, charges: number, aside: number?): number
	hold(PAST, left * DRAIN, charges, DRAIN)
	ClientHarness.check(harness)
	local haul = assert(OwnHaul.of(ctx), "expected a plot")
	local pace = HaulRules.pace(haul, false)
	local z = EDGE - seconds * pace
	hold(Vector3.new(ZONE.center.x, 3, z - 5 + (aside or 0)), 90, charges, DRAIN)
	ClientHarness.check(harness)
	hold(Vector3.new(ZONE.center.x, 3, z), left * DRAIN, charges, DRAIN)
	ClientHarness.check(harness)
	return pace
end

describe("Danger a few steps from home", function()
	it("asks nobody to stop who gets there before a Calm would begin", function()
		near(3, 5, 1)
		expect(says(CALM)).toBe(false)
		expect(says(RUN)).toBe(true)
		-- On their plot there is nowhere to run.
		near(1, 3, 1)
		expect(says(CALM)).toBe(false)
		expect(says(RUN)).toBe(false)
	end)

	it("still asks it farther away, and when the beast would wake up before", function()
		near(5, 5.5, 1)
		expect(says(CALM)).toBe(true)
		near(3, 2, 1)
		expect(says(CALM)).toBe(true)
	end)
end)

describe("Danger on the way to the delivery zone", function()
	it("asks it of who walks round more than there, who would not get home in time", function()
		near(3, 5, 1, 3)
		expect(says(CALM)).toBe(true)
	end)

	it("does not send home and stop by turns who slows down a little", function()
		local pace = near(3.3, 5.9, 1)
		expect(says(RUN)).toBe(true)
		local step = 0.8 * pace * BeastLook.ViewCheckSeconds
		harness.ownPosition = (harness.ownPosition :: Vector3) + Vector3.new(0, 0, step)
		ClientHarness.check(harness)
		expect(says(RUN)).toBe(true)
	end)

	it("does not come and go with who rubs against a wall", function()
		local pace = near(3, 5.9, 1)
		local step = Vector3.new(0, 0, pace * BeastLook.ViewCheckSeconds)
		ClientHarness.check(harness)
		expect(says(CALM)).toBe(true)
		harness.ownPosition = (harness.ownPosition :: Vector3) + step
		ClientHarness.check(harness)
		expect(says(CALM)).toBe(true)
		-- But who goes on gets there: it does not last until their door.
		harness.clock:advance(Config.OrderSeconds)
		harness.ownPosition = (harness.ownPosition :: Vector3) + step
		ClientHarness.check(harness)
		expect(says(CALM)).toBe(false)
		expect(says(RUN)).toBe(true)
	end)

	it("asks it of who stands there, who gets nowhere", function()
		near(3, 5, 1)
		expect(says(CALM)).toBe(false)
		ClientHarness.check(harness)
		expect(says(CALM)).toBe(true)
	end)
end)

describe("Danger on the trip after one that got home", function()
	-- The player is sent home with a beast, `rest` happens, and then they come with one from farther away than a
	-- Calm takes.
	local function comeAgain(rest: () -> ())
		local pace = near(3.3, 5.9, 1)
		expect(says(RUN)).toBe(true)
		rest()
		for _, studs in { 6 * pace, 4 * pace + 5 } do
			harness.ownPosition = Vector3.new(ZONE.center.x, 3, EDGE - studs)
			ClientHarness.check(harness)
		end
		hold(Vector3.new(ZONE.center.x, 3, EDGE - 4 * pace), 5.9 * DRAIN, 1, DRAIN)
	end

	it("does not send home sooner for having done it before", function()
		comeAgain(function()
			ShopSteps.pushRaw(harness, { trip = {} })
		end)
		expect(says(CALM)).toBe(true)
	end)

	it("nor when the next one was there before the last one had gone", function()
		comeAgain(function()
			hold(harness.ownPosition :: Vector3, 90, 1, DRAIN)
		end)
		expect(says(CALM)).toBe(true)
	end)
end)

describe("Danger of a cage that breaks", function()
	-- A beast awake in a cart that has `cage` of 100 left and loses `rate` each second, with `charges` of Calm.
	local function haul(cage: number, rate: number, charges: number)
		local now = harness.clock:now()
		local beast = { id = "b1", species = "meadow_common", value = 0, at = now, rate = 0 }
		local state = { value = cage, at = now, rate = rate }
		local cart = { index = 1, slots = 2, mode = "out", cage = state, cageMax = 100 }
		ShopSteps.pushRaw(harness, { trip = { beast }, calmCharges = charges, cart = cart })
		ClientHarness.advance(harness, 0)
	end

	it("says it once little is left, and what helps", function()
		haul(34, 5, 1)
		expect(says(CALM)).toBe(true)
		harness.clock:advance(1)
		ClientHarness.check(harness)
		expect(says("Cage breaking! Press Calm!")).toBe(true)
		expect(isRed()).toBe(true)

		haul(20, 5, 0)
		expect(says("Cage breaking! Run home!")).toBe(true)
	end)

	it("says it with seconds to do something, however much is left, when it goes fast", function()
		haul(90, 20, 1)
		expect(says(CALM)).toBe(true)
		harness.clock:advance(0.6)
		ClientHarness.check(harness)
		expect(says("Cage breaking! Press Calm!")).toBe(true)
	end)

	it("speaks only of the beast while nothing hits the cage, however little is left", function()
		haul(20, 0, 1)
		expect(says(CALM)).toBe(true)
	end)
end)

describe("Danger and the rest of the screen", function()
	it("stands aside behind a panel and the offer of a Second Chance", function()
		carry(2, 1)
		ctx.PanelControls.open("Shop")
		expect(says(CALM)).toBe(false)
		ctx.PanelControls.close()
		expect(says(CALM)).toBe(true)

		local now = harness.clock:now()
		local window = { openedAt = now, endsAt = now + 5, requested = false }
		ShopSteps.pushRaw(harness, { escape = window })
		expect(says(CALM)).toBe(false)
	end)

	it("goes before a toast, whichever of them came first", function()
		local Toast = require(UI.Primitives.Toast)
		local toasts = Toast.new(stage, { seconds = 60 })
		Toast.show("Your cart broke!", "bad")
		expect(Toast.isShowing()).toBe(true)

		carry(2, 1)
		expect({ says(CALM), Toast.isShowing() }).toEqual({ true, false })
		Toast.show("Not enough coins!", "bad")
		expect({ says(CALM), Toast.isShowing() }).toEqual({ true, false })
		toasts.destroy()
	end)

	it("takes no touch", function()
		for _, screen in { edge.instance, order.instance } do
			for _, piece in screen:GetDescendants() do
				expect(piece:IsA("GuiObject") and piece.Active).toBe(false)
			end
		end
	end)
end)
