--!strict
-- Tests for SleepBar: one bar per carried beast at the top of the HUD, computed on the clock the
-- client shares with the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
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

describe("SleepBar in a cart", function()
	it("shows one row per beast in the cart and marks the awake one", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		local asleep =
			{ id = "beast-1", species = "meadow_common", value = 90, at = 1000, rate = 0 }
		local awake = { id = "beast-2", species = "meadow_rare", value = 0, at = 1000, rate = 0 }
		local third = { id = "beast-3", species = "meadow_common", value = 50, at = 1000, rate = 0 }

		listener({ values = { trip = { asleep, awake, third } }, cleared = {} })
		ClientHarness.check(harness)

		expect(Probe.texts(screen.instance)).toEqual({ "Sleep 90%", "Awake!", "Sleep 50%" })
		-- The bar of an awake beast is full of danger, not empty.
		local filled = {}
		for _, row in screen.instance:GetChildren() do
			local fill = row:FindFirstChild("Fill", true)
			if fill and fill:IsA("Frame") then
				table.insert(filled, fill.Size.X.Scale)
			end
		end
		expect(filled[2]).toBe(1)
	end)
end)

describe("SleepBar of a bigger cart", function()
	it("puts three or more beasts in two columns, no wider than one row", function()
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		local cargo = {}
		for index = 1, 4 do
			table.insert(cargo, {
				id = `beast-{index}`,
				species = "meadow_common",
				value = 90,
				at = 1000,
				rate = 0,
			})
		end

		listener({ values = { trip = cargo }, cleared = {} })

		local places: { UDim2 } = {}
		for _, row in screen.instance:GetChildren() do
			if row:IsA("Frame") then
				table.insert(places, row.Position)
				expect(row.Position.X.Offset + row.Size.X.Offset).toBeLessThanOrEqual(290)
			end
		end
		expect(#places).toBe(4)
		expect(places[2].Y).toEqual(places[1].Y)
		expect(places[2].X.Offset).toBeGreaterThan(0)
		expect(places[3].X).toEqual(places[1].X)
		expect(places[3].Y.Offset).toBeGreaterThan(0)
	end)
end)

describe("SleepBar on a phone", function()
	it("puts two beasts side by side, and the cage under them higher than on a tablet", function()
		local HudLayout = require(UI.Hud.HudLayout)
		expect(HudLayout.sleepColumns(1, true)).toBe(1)
		expect(HudLayout.sleepColumns(2, true)).toBe(2)
		expect(HudLayout.sleepColumns(2, false)).toBe(1)
	end)

	it("ends the row of the cart over the head of the character, whatever they carry", function()
		local HudLayout = require(UI.Hud.HudLayout)
		-- Measured in the engine with the camera that shows each cart: the head starts 124 px from the top
		-- of the layer of a phone.
		for count = 1, 6 do
			local cage = HudLayout.underSleep(count, true) + HudLayout.cartRow(true)
			expect(cage).toBeLessThanOrEqual(112)
		end
	end)
end)

-- What a phone shows of a cart whose beasts hold `values`, and how many lines it takes.
local function onPhone(values: { number }): ({ string }, number)
	screen.destroy()
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(832, 395)
	layer.Parent = stage
	task.wait()
	screen = require(UI.Hud.SleepBar).build(layer, ctx)
	local cargo = {}
	for index, value in values do
		local bar =
			{ id = `b{index}`, species = "meadow_common", value = value, at = 1000, rate = 0 }
		table.insert(cargo, bar)
	end
	assert(harness.stateListener, "no listener")({ values = { trip = cargo }, cleared = {} })
	local lines: { [number]: true }, count = {}, 0
	for _, bar in screen.instance:GetDescendants() do
		local row = if bar.Name == "ProgressBar" then bar.Parent :: Frame else nil
		if row and row.Visible then
			count += if lines[row.Position.Y.Offset] then 0 else 1
			lines[row.Position.Y.Offset] = true
			expect((bar :: GuiObject).Size.X.Offset).toBeGreaterThanOrEqual(100)
			expect(row.Position.X.Offset + row.Size.X.Offset).toBeLessThanOrEqual(324)
		end
	end
	return Probe.texts(screen.instance), count
end

describe("SleepBar of a big cart on a phone", function()
	it("sums up a full cart that sleeps in one bar", function()
		expect({ onPhone({ 90, 82, 95, 90, 88, 91 }) }).toEqual({ { "6 asleep 82%" }, 1 })
	end)

	it("shows whole the two in most danger, in one line with the rest", function()
		expect({ onPhone({ 90, 20, 95, 0, 88, 91 }) }).toEqual({
			{ "Sleep 20%", "Awake!", "4 asleep 88%" },
			1,
		})
		expect({ onPhone({ 28, 20, 95, 5 }) }).toEqual({
			{ "Sleep 20%", "Sleep 5%", "2 more 28%" },
			1,
		})
	end)
end)

describe("SleepBar of a big cart on a phone, as time goes by", function()
	it("moves on as they turn restless, with the same cargo", function()
		onPhone({ 90, 90, 90 })
		local cargo = {}
		for index = 1, 3 do
			local rate = if index == 2 then 10 else 0
			table.insert(cargo, {
				id = `b{index}`,
				species = "meadow_common",
				value = 90,
				at = harness.clock:now(),
				rate = rate,
			})
		end
		assert(harness.stateListener, "no listener")({ values = { trip = cargo }, cleared = {} })
		expect(Probe.texts(screen.instance)).toEqual({ "3 asleep 90%" })
		elapse(7)
		expect(Probe.texts(screen.instance)).toEqual({ "Sleep 20%", "2 asleep 90%" })
	end)
end)

describe("SleepBar and the bumps", function()
	it("jolts with a bump, the more it took the harder, and settles", function()
		-- How far the bar turns at most in `seconds`.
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
		local function bump(hazard: string): number
			ClientHarness.notice(harness, { kind = "bump", hazard = hazard })
			return most(1)
		end
		carry(90, 0)
		expect(most(0.2)).toBe(0)
		local pothole, ram = bump("pothole"), bump("ram")
		-- Running takes twice as much, but the bar stays off the row under it.
		ctx.Input.ActionBegan:Fire("Sprint")
		expect(bump("ram")).toBeLessThanOrEqual(6)
		expect(pothole).toBeGreaterThan(1.5)
		expect(ram).toBeGreaterThan(pothole * 1.5)
		expect(most(0.2)).toBe(0)
	end)
end)

describe("SleepBar moods", function()
	it("trembles while restless, and only then", function()
		local function turns(): boolean
			local bar = screen.instance:FindFirstChild("ProgressBar", true)
			assert(bar and bar:IsA("GuiObject"), "expected a bar")
			local moved = false
			for _ = 1, 10 do
				harness.frame:Fire(1 / 60)
				moved = moved or math.abs(bar.Rotation) > 0.5
			end
			return moved
		end
		carry(90, 0)
		expect(turns()).toBe(false)
		carry(20, 0)
		expect(turns()).toBe(true)
		carry(0, 0)
		expect(turns()).toBe(false)
	end)

	it("asks for a Calm for one that is awake in the cart at home, and only there", function()
		local values = Steps.trip(1)
		values.trip = { { id = "b1", species = "meadow_common", value = 0, at = 1000, rate = 0 } }
		harness.ownPosition = Steps.wild
		Steps.push(harness, values)
		expect(Probe.texts(screen.instance)).toEqual({ "Awake!" })

		harness.ownPosition = Steps.home
		ClientHarness.check(harness)

		expect(Probe.texts(screen.instance)).toEqual({ "Use Calm!" })
	end)
end)
