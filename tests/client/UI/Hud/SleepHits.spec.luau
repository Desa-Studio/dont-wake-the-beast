--!strict
-- Tests for SleepHits: what the Sleep bars do when something takes sleep at once: they jolt and say how much
-- it took for a moment.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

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
	jest.restoreAllMocks()
	ClientHarness.destroy(harness)
end)

-- The server says now that the bars of the cargo hold `values` and lose `rate` each second.
local function hold(values: { number }, rate: number?)
	local cargo = {}
	for index, value in values do
		table.insert(cargo, {
			id = `b{index}`,
			species = "meadow_common",
			value = value,
			at = harness.clock:now(),
			rate = rate or 0,
		})
	end
	assert(harness.stateListener, "no listener")({ values = { trip = cargo }, cleared = {} })
end

local function bump()
	ClientHarness.notice(harness, { kind = "bump", hazard = "rock" })
end

-- The server says that the player hit something, which left the bars at `values`.
local function hit(values: { number })
	hold(values)
	bump()
end

local function texts(): { string }
	return Probe.texts(screen.instance)
end

local function elapse(seconds: number)
	harness.clock:advance(seconds)
	ClientHarness.check(harness)
end

-- How far the first bar turns at most in `seconds`.
local function most(seconds: number): number
	local bar = screen.instance:FindFirstChild("ProgressBar", true)
	assert(bar and bar:IsA("GuiObject"), "expected a bar")
	local found = 0
	for _ = 1, math.round(seconds * 60) do
		harness.frame:Fire(1 / 60)
		found = math.max(found, math.abs(bar.Rotation))
	end
	return found
end

describe("A bar that loses sleep at once", function()
	it("says how much, and then what is left", function()
		hold({ 90 })
		hit({ 82 })
		expect(texts()).toEqual({ "-8" })
		elapse(0.5)
		expect(texts()).toEqual({ "-8" })
		elapse(0.6)
		expect(texts()).toEqual({ "Sleep 82%" })
	end)

	it("says the last one when another comes", function()
		hold({ 90 })
		hit({ 82 })
		elapse(0.5)
		hit({ 62 })
		elapse(0.7)
		expect(texts()).toEqual({ "-20" })
		elapse(0.4)
		expect(texts()).toEqual({ "Sleep 62%" })
	end)

	it("says that it woke up and not what that took", function()
		hold({ 6 })
		hit({ 0 })
		expect(texts()).toEqual({ "Awake!" })
	end)
end)

describe("A hit and its notice", function()
	it("come in any order", function()
		hold({ 90 })
		bump()
		expect(texts()).toEqual({ "Sleep 90%" })
		hold({ 82 })
		expect(texts()).toEqual({ "-8" })
	end)

	it("are one: what a Calm that did not complete takes at once is no hit", function()
		hold({ 90 })
		hold({ 85 })
		expect(texts()).toEqual({ "Sleep 85%" })
		expect(most(0.3)).toBe(0)
		-- Nor is it that of a bump that comes later.
		elapse(2)
		bump()
		expect(texts()).toEqual({ "Sleep 85%" })
	end)
end)

describe("A bar that loses nothing at once", function()
	it("does not take the time for a hit, nor a new rate", function()
		hold({ 90 }, 4)
		elapse(3)
		hold({ 78 }, 0)
		expect(texts()).toEqual({ "Sleep 78%" })
		expect(most(0.3)).toBe(0)
	end)

	it("says nothing of a Calm, nor of another beast", function()
		hold({ 40 })
		hold({ 75 })
		expect(texts()).toEqual({ "Sleep 75%" })
		hold({})
		hold({ 50 })
		expect(texts()).toEqual({ "Sleep 50%" })
	end)
end)

describe("The jolt of a hit", function()
	it("is harder the more it took, never too much, and settles", function()
		hold({ 100 })
		expect(most(0.2)).toBe(0)
		hit({ 92 })
		local pothole = most(1)
		hit({ 72 })
		local ram = most(1)
		hit({ 32 })
		expect(most(1)).toBeLessThanOrEqual(6)
		expect(pothole).toBeGreaterThan(1.5)
		expect(ram).toBeGreaterThan(pothole * 1.5)
	end)
end)

describe("A hit for who asked for less motion", function()
	it("says how much without a jolt, nor does a restless bar tremble", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		jest.spyOn(CameraShot, "isStill").mockReturnValue(true)
		hold({ 40 })
		hit({ 20 })
		expect(texts()).toEqual({ "-20" })
		expect(most(0.5)).toBe(0)
	end)
end)

describe("A hit on a full cart", function()
	it("shows on a phone in the bar that sums up the rest", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.SleepBar).build(layer, ctx)
		hold({ 90, 28, 95, 88 })
		hit({ 82, 20, 87, 80 })
		expect(texts()).toEqual({ "-8", "-8" })
		elapse(1.1)
		expect(texts()).toEqual({ "Sleep 20%", "3 asleep 80%" })
	end)
end)
