--!strict
-- Tests for what the screen says and what the Calm button does together: an order to press it never shows while
-- the button is off, and a press does nothing (spec 012, AM).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local SpawnRules = require(ReplicatedStorage.Shared.Rules.SpawnRules)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
local CALM = "Stop! Press Calm!"

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screens: { ClientContext.ScreenHandle }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	-- The order first: it looks before the button in the same frame.
	screens = {
		require(UI.Hud.DangerOrder).build(stage, ctx),
		require(UI.Hud.CalmButton).build(stage, ctx),
	}
end)

afterEach(function()
	for _, screen in screens do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function isOrdered(): boolean
	return (screens[1].instance :: Frame).Visible and Probe.shows(screens[1].instance, CALM)
end

local function isLit(): boolean
	local button = screens[2].instance:FindFirstChild("Button", true)
	assert(button and button:IsA("ImageButton"), "expected the Calm button")
	return button.Selectable
end

-- A bar of `id` with `value` now.
local function bar(id: string, value: number): { [string]: unknown }
	local now = harness.clock:now()
	return { id = id, species = "meadow_rare", value = value, at = now, rate = 2 }
end

-- Has a player `z` deep with `speed` calm a beast that was at 5, and whoever else is in `others`.
local function calmAt(z: number, speed: number, others: { number })
	harness.ownPosition = Vector3.new(0, 3, z)
	local function load(value: number): { unknown }
		local bars: { unknown } = { bar("one", value) }
		for index, other in others do
			table.insert(bars, bar(`other{index}`, other))
		end
		return bars
	end
	ShopSteps.pushRaw(harness, { plot = 4, speed = speed, calmCharges = 3, trip = load(5) })
	ShopSteps.pushRaw(harness, { calm = { endsAt = harness.clock:now() + TripConfig.CalmSeconds } })
	harness.clock:advance(TripConfig.CalmSeconds)
	-- Each time the Calm ends at another moment between two looks of the button.
	ClientHarness.advance(harness, 0.1)
	local after = load(5 + TripConfig.CalmGain)
	ShopSteps.pushRaw(harness, { calmCharges = 2, trip = after }, { "calm" })
end

-- How many frames of the next two seconds ask for a press that does nothing, and how many ask for one.
local function watch(): (number, number)
	local wrong, asked = 0, 0
	for _ = 1, 40 do
		ClientHarness.advance(harness, 0.05)
		-- A friend who comes and goes has the order look again, and not the button.
		local helper = { name = "Kid2", endsAt = harness.clock:now() + 1 }
		ShopSteps.pushRaw(harness, { helper = helper })
		ShopSteps.pushRaw(harness, {}, { "helper" })
		if isOrdered() then
			asked += 1
			wrong += if isLit() and not ctx.TripControls.isTooSoon() then 0 else 1
		end
	end
	return wrong, asked
end

describe("The order to press Calm and its button, just after a Calm", function()
	it("never contradict each other with one beast, all along Meadow", function()
		local strip, total = WorldLayout.biome("Meadow"), 0
		for _, speed in { 300, 3000 } do
			for along = 10, strip.length - 10, 10 do
				calmAt(-(strip.start + along), speed, {})
				local wrong, asked = watch()
				expect({ speed, along, wrong }).toEqual({ speed, along, 0 })
				total += asked
			end
		end
		-- It is still asked for, once the button is back.
		expect(total > 0).toBe(true)
	end)

	it("ask at once for the other beast of a cart that is about to wake up", function()
		calmAt(-300, 300, { 8 })
		expect({ isOrdered(), isLit() }).toEqual({ true, true })
		expect((watch())).toBe(0)
	end)
end)

-- Where a new player is: right before the potholes of Meadow on the way home, or past them.
local ROWS = SpawnRules.potholeRows("Meadow")
local BEFORE, PAST = ROWS[#ROWS] - 3, ROWS[1] + 3

-- Whether the order shows, and whether the button can be pressed, with a cart of `bars`, each a value, what it loses
-- per second and whether it is kept: for a new player at `z`, or a fast one far from home.
local function saysOf(bars: { { any } }, z: number?): { boolean }
	local trip, now = {}, harness.clock:now()
	for index, one in bars do
		table.insert(trip, {
			id = `b{index}`,
			species = "meadow_rare",
			value = one[1],
			at = now,
			rate = one[2],
			isKept = one[3],
		})
	end
	harness.ownPosition = Vector3.new(0, 3, z or -300)
	local speed = if z then nil else 300
	ShopSteps.pushRaw(harness, { plot = 1, speed = speed, calmCharges = 2, trip = trip })
	ClientHarness.check(harness)
	return { isOrdered(), isLit() }
end

describe("The order to press Calm and what it raises", function()
	it("is of the one that wakes up first, though another bar is lower", function()
		expect(saysOf({ { 60, 0.7 }, { 65, 3.2 } })).toEqual({ false, true })
		expect(saysOf({ { 12, 0.7 }, { 60, 0.8 } }, PAST)).toEqual({ false, true })
		expect(saysOf({ { 12, 0.7 }, { 18, 3.2 } }, PAST)).toEqual({ true, true })
	end)

	it("is of a low one that lasts long, though a fuller one would wake up before it", function()
		expect(saysOf({ { 9, 0.7 }, { 40, 3.2 } }, BEFORE)).toEqual({ true, true })
	end)

	it("stays while the seconds of another one begin to count", function()
		saysOf({ { 9, 0.7 }, { 34.5, 3.2 } }, BEFORE)
		for _ = 1, 8 do
			harness.clock:advance(0.1)
			ClientHarness.check(harness)
			expect(isOrdered()).toBe(true)
		end
	end)

	it("is not of one that does not get to wake up", function()
		expect(saysOf({ { 16, 3, true } })).toEqual({ false, true })
		expect(saysOf({ { 16, 3, true }, { 80, 1 } })).toEqual({ false, true })
		expect(saysOf({ { 16, 3, true }, { 18, 3.2 } })).toEqual({ true, true })
	end)
end)
