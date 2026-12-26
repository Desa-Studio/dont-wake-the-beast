--!strict
-- Tests for SleepBar at the end: the bar of the beast that wakes up first says in how many seconds (spec 012, BG).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local layer: Frame
local screens: { ClientContext.ScreenHandle }

-- Builds the bar, and the red of the danger beside it, on a screen `width` wide.
local function build(width: number, height: number)
	layer.Size = UDim2.fromOffset(width, height)
	task.wait()
	screens = {
		require(UI.Hud.SleepBar).build(layer, ctx),
		require(UI.Hud.DangerEdge).build(layer, ctx),
	}
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	layer = Instance.new("Frame")
	layer.Parent = stage
	build(1280, 720)
end)

local function close()
	for _, screen in screens do
		screen.destroy()
	end
end

afterEach(function()
	close()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Has the player carry beasts that hold `bars`, each a value and what it loses per second.
local function carry(bars: { { number } })
	local trip, now = {}, harness.clock:now()
	for index, bar in bars do
		local id = `b{index}`
		table.insert(
			trip,
			{ id = id, species = "meadow_common", value = bar[1], at = now, rate = bar[2] }
		)
	end
	ShopSteps.pushRaw(harness, { trip = trip, calmCharges = 2 })
end

local function says(): { string }
	return Probe.texts(screens[1].instance)
end

local function elapse(seconds: number)
	harness.clock:advance(seconds)
	ClientHarness.check(harness)
end

describe("SleepBar with ten seconds or less", function()
	it("says in how many it wakes up, and a percent before that", function()
		carry({ { 24, 2 } })
		expect(says()).toEqual({ "Sleep 24%" })
		elapse(2)
		expect(says()).toEqual({ "Wakes in 10s" })
		elapse(3.5)
		expect(says()).toEqual({ "Wakes in 7s" })
		elapse(6.5)
		expect(says()).toEqual({ "Awake!" })
	end)

	it("counts down one by one, and turns red with the six", function()
		carry({ { 24, 2 } })
		local last, seen = 11, 0
		for _ = 1, 119 do
			harness.clock:advance(0.1)
			ClientHarness.check(harness)
			local seconds = tonumber(string.match(says()[1], "^Wakes in (%d+)s$"))
			if seconds then
				expect(seconds == last or seconds == last - 1).toBe(true)
				last, seen = seconds, seen + 1
				expect((screens[2].instance :: Frame).Visible).toBe(seconds <= 6)
			end
		end
		expect({ last, seen > 90 }).toEqual({ 1, true })
	end)

	it("goes back to the percent with a Calm, from its first moment", function()
		carry({ { 10, 2 } })
		expect(says()).toEqual({ "Wakes in 5s" })
		ShopSteps.pushRaw(harness, { calm = { endsAt = harness.clock:now() + 2 } })
		carry({ { 10, 0 } })
		for _ = 1, 8 do
			elapse(0.25)
			expect(says()).toEqual({ "Sleep 10%" })
		end
		ShopSteps.pushRaw(harness, {}, { "calm" })
		carry({ { 45, 2 } })
		expect(says()).toEqual({ "Sleep 45%" })
	end)
end)

describe("SleepBar of a cart with ten seconds or less", function()
	it("says it of the one that wakes up first, though another bar is lower", function()
		carry({ { 15, 0.7 }, { 20, 3.2 } })
		expect(says()).toEqual({ "Sleep 15%", "Wakes in 7s" })
		carry({ { 12, 2 }, { 16, 2 } })
		expect(says()).toEqual({ "Wakes in 6s", "Sleep 16%" })
	end)

	it("shows that one whole on a phone, though it does not look restless yet", function()
		close()
		build(832, 395)
		carry({ { 90, 1 }, { 31, 3.2 }, { 80, 1 } })
		expect(says()).toEqual({ "Wakes in 10s", "2 asleep 80%" })
	end)
end)

describe("SleepBar of a beast that does not get to wake up", function()
	it("keeps the percent, and leaves the seconds to another that does", function()
		local now = harness.clock:now()
		local kept =
			{ id = "b1", species = "meadow_rare", value = 20, at = now, rate = 3, isKept = true }
		local other = { id = "b2", species = "meadow_common", value = 18, at = now, rate = 2 }
		ShopSteps.pushRaw(harness, { trip = { kept } })
		expect(says()).toEqual({ "Sleep 20%" })
		ShopSteps.pushRaw(harness, { trip = { kept, other } })
		expect(says()).toEqual({ "Sleep 20%", "Wakes in 9s" })
	end)
end)

describe("SleepBar of the first trip", function()
	it("says the seconds of another beast than the first one, which may wake up", function()
		ShopSteps.pushRaw(harness, { tutorial = { step = 2, goal = "deliver" } })
		carry({ { 18, 2 } })
		expect(says()).toEqual({ "Wakes in 9s" })
	end)
end)

describe("SleepBar while the server says that it did not wake up yet", function()
	it("stays at its last second, and says no Awake!", function()
		local now = harness.clock:now()
		local bar =
			{ id = "b1", species = "meadow_common", value = 3, at = now, rate = 2, least = 1 }
		ShopSteps.pushRaw(harness, { trip = { bar } })
		expect(says()).toEqual({ "Wakes in 2s" })
		for _ = 1, 6 do
			elapse(0.5)
			expect(says()[1] == "Wakes in 1s" or says()[1] == "Wakes in 2s").toBe(true)
		end
		expect(says()).toEqual({ "Wakes in 1s" })
	end)
end)
