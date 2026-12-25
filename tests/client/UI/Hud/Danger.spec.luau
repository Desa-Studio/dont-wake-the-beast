--!strict
-- Tests for Danger, DangerEdge and DangerOrder: what the screen says while a beast is about to wake up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
local Theme = require(UI.Theme)
local CALM, RUN = "Stop! Use Calm!", "Run home!"
-- What the bar loses each second.
local RATE = 5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local edge: ClientContext.ScreenHandle
local order: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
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
		expect(says(RUN)).toBe(true)
		ShopSteps.pushRaw(harness, { helper = { name = "Kid2", endsAt = harness.clock:now() + 2 } })
		ClientHarness.advance(harness, 0)
		expect(says(RUN)).toBe(false)
		expect(Stage.waitFor(function()
			return not isRed()
		end)).toBe(true)
		ShopSteps.pushRaw(harness, {}, { "helper" })
		ClientHarness.advance(harness, 0)
		expect(says(RUN)).toBe(true)
	end)
end)

describe("Danger", function()
	it("comes only when the beast is about to wake up", function()
		carry(Theme.Hud.Danger.Seconds + 2, 1)
		expect(isRed()).toBe(false)
		expect(says(CALM)).toBe(false)

		harness.clock:advance(2.5)
		ClientHarness.check(harness)
		expect(isRed()).toBe(true)
		expect(says(CALM)).toBe(true)
	end)

	it("sends home who has no Calm left, and nobody who is there", function()
		carry(2, 0)
		expect(says(RUN)).toBe(true)

		Steps.push(harness, { plot = 1 })
		harness.ownPosition = Steps.home
		ClientHarness.check(harness)
		expect(says(RUN)).toBe(false)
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

	it("lets a toast answer first", function()
		carry(2, 1)
		local Toast = require(UI.Primitives.Toast)
		local toasts = Toast.new(stage, { seconds = 0.1 })
		Toast.show("Stand still!", "bad")
		expect(says(CALM)).toBe(false)
		expect(isRed()).toBe(true)

		expect(Stage.waitFor(function()
			return says(CALM)
		end)).toBe(true)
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
