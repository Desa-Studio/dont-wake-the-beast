--!strict
-- Tests for SleepBar: one bar per carried beast at the top of the HUD, computed on the clock the
-- client shares with the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local TONES = require(UI.Theme).Colors.Tones

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.SleepBar).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Sends the trip state with one bar that holds `value` at the start of the fake clock.
local function carry(value: number, rate: number)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	local bar = { id = "beast-1", species = "meadow_common", value = value, at = 1000, rate = rate }
	listener({ values = { trip = { bar } }, cleared = {} })
end

-- Moves the shared clock on by `seconds` and lets the bar look again.
local function elapse(seconds: number)
	harness.clock:advance(seconds)
	ClientHarness.check(harness)
end

-- The first bar on screen: how full it is, what it says and the colors of its fill.
local function shown(): (number, string, ColorSequence)
	local bar = screen.instance:FindFirstChild("ProgressBar", true)
	local fill = bar and bar:FindFirstChild("Fill")
	local text = bar and bar:FindFirstChild("Text", true)
	local gradient = fill and fill:FindFirstChildWhichIsA("UIGradient")
	assert(fill and fill:IsA("Frame") and text and text:IsA("TextLabel") and gradient, "a bar")
	return fill.Size.X.Scale, text.Text, gradient.Color
end

local function isShown(): boolean
	local root = screen.instance
	return root:IsA("GuiObject") and root.Visible
end

describe("SleepBar", function()
	it("shows no bar while nothing is carried", function()
		expect(isShown()).toBe(false)

		carry(100, 2)
		expect(isShown()).toBe(true)
	end)

	it("shows the bar falling with the shared clock", function()
		carry(100, 2)

		elapse(10)

		local fill, text = shown()
		expect(fill).toBeCloseTo(0.8)
		expect(text).toBe("Sleep 80%")
	end)

	it("turns warn when restless and danger when awake", function()
		carry(31, 1)

		elapse(2)
		expect(select(3, shown()) == TONES.warn.Fill).toBe(true)

		elapse(30)
		expect(select(3, shown()) == TONES.danger.Fill).toBe(true)
	end)

	it("does not create instances while the bar falls", function()
		carry(100, 2)
		elapse(1)
		expect((shown())).toBeCloseTo(0.98)
		local before = #screen.instance:GetDescendants()

		elapse(40)

		expect(#screen.instance:GetDescendants()).toBe(before)
	end)
end)
