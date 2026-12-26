--!strict
-- Tests for CaptureGesture: the finger that shows on the Capture button that it is held, with the bar that fills,
-- and what a tap too short is told (spec 012, BF).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local TUTORIAL: { [string]: unknown } = { plot = 1, tutorial = { step = 1, goal = "capture" } }
table.freeze(TUTORIAL)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
-- What the player was told, as "tone text".
local told: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.preferredInput = Enum.PreferredInput.Touch
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	told = {}
	jest.spyOn(require(UI.Primitives.Toast), "show")
		.mockImplementation(function(text: string, tone: string)
			table.insert(told, `{tone} {text}`)
		end)
	screen = require(UI.Hud.CaptureButton).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function piece(name: string): GuiObject
	local found = screen.instance:FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected {name}`)
	return found
end

-- How much of the bar is full, or nil while there is no bar.
local function filled(): number?
	local bar = piece("ProgressBar")
	return if bar.Visible then (bar:FindFirstChild("Fill") :: Frame).Size.X.Scale else nil
end

local function hasFinger(): boolean
	return piece("HoldFinger").Visible
end

local function sleeper(species: string)
	ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0)):SetAttribute("Species", species)
	ClientHarness.check(harness)
end

local function tap()
	ctx.Input.ActionBegan:Fire("Capture")
	ClientHarness.advance(harness, 0.1)
	ctx.Input.ActionEnded:Fire("Capture")
end

-- How much the bar goes up and down in the time the finger takes to do it all once.
local function swing(): (number, number)
	local least: number, most: number = math.huge, 0
	for _ = 1, 40 do
		ClientHarness.advance(harness, 0.1)
		local value: number = filled() or 0
		least, most = math.min(least, value), math.max(most, value)
	end
	return least, most
end

describe("The finger that holds Capture", function()
	it("shows a new player how it is done, over and over", function()
		Steps.push(harness, TUTORIAL)
		sleeper("meadow_common")

		expect(hasFinger()).toBe(true)
		local least, most = swing()
		expect(least).toBeLessThan(0.1)
		expect(most).toBeGreaterThan(0.9)
	end)

	it(
		"goes away with the press, whose bar is the real one, and for good with the beast",
		function()
			Steps.push(harness, TUTORIAL)
			sleeper("meadow_common")
			ClientHarness.advance(harness, 1)

			ctx.Input.ActionBegan:Fire("Capture")
			expect(hasFinger()).toBe(false)
			ClientHarness.advance(harness, 0.5)
			expect(hasFinger()).toBe(false)
			expect(filled()).toBeCloseTo(0.5 / TripConfig.CaptureHoldSeconds, 2)

			ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds)
			Steps.push(harness, Steps.trip(1))
			ctx.Input.ActionEnded:Fire("Capture")
			Steps.push(harness, { trip = {} })
			expect(hasFinger()).toBe(false)
		end
	)
end)

describe("The finger that holds Capture and who it is for", function()
	it("is not there for who comes back later in the tutorial, with a beast caught", function()
		Steps.push(harness, { plot = 1, tutorial = { step = 5, goal = "rare" } })
		sleeper("meadow_common")
		expect(hasFinger()).toBe(false)
	end)

	it("goes from the button to its key when the player takes the keyboard", function()
		Steps.push(harness, TUTORIAL)
		sleeper("meadow_common")
		local look = require(UI.Theme).Guide.Finger
		expect(piece("HoldFinger").Position).toBe(look.OnButton)
		ClientHarness.setPreferredInput(harness, Enum.PreferredInput.KeyboardAndMouse)
		expect(piece("HoldFinger").Position).toBe(look.OnKey)
	end)

	it("is not there for who knows, until a tap too short", function()
		sleeper("meadow_common")
		ClientHarness.advance(harness, 1)
		expect(hasFinger()).toBe(false)
		expect(filled()).toBeNil()

		tap()

		expect(hasFinger()).toBe(true)
	end)

	it("does not ask to hold a beast of a closed biome", function()
		Steps.push(harness, TUTORIAL)
		sleeper("swamp_common")
		expect(hasFinger()).toBe(false)
		tap()
		expect(hasFinger()).toBe(false)
		expect(filled()).toBeNil()
	end)

	it("keeps still, down and with some of the bar full, for who wants less motion", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		Steps.push(harness, TUTORIAL)
		sleeper("meadow_common")

		expect(hasFinger()).toBe(true)
		local least, most = swing()
		expect(least).toBe(most)
		expect(least).toBeGreaterThan(0.3)
	end)
end)

describe("What a tap too short is told", function()
	it("is a tip and not an error", function()
		sleeper("meadow_common")
		tap()
		expect(told).toEqual({ "tip Hold it a little longer!" })
	end)

	it("stays an error for a beast of a closed biome", function()
		sleeper("swamp_common")
		tap()
		expect(told).toEqual({ "bad Unlock Swamp first!" })
	end)
end)
