--!strict
-- Tests for HandsFull (spec 007, J2): with a beast on board the buttons and the counters go, and they
-- come back once it is delivered or lost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- How long the pieces may take to come back.
local BACK_SECONDS = 0.5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screens: { ClientContext.ScreenHandle }

local function mount()
	screens = {
		require(UI.Hud.PanelButtons).build(stage, ctx),
		require(UI.Hud.CoinsCounter).build(stage, ctx),
		require(UI.Hud.SpeedCounter).build(stage, ctx),
	}
end

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screens = {}
end)

afterEach(function()
	for _, screen in screens do
		screen.destroy()
	end
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function carry(count: number)
	local cargo = {}
	for index = 1, count do
		local bar = { id = `b{index}`, species = "meadow_common", value = 90, at = 1000, rate = 1 }
		table.insert(cargo, bar)
	end
	ShopSteps.pushRaw(harness, { trip = cargo })
end

-- How many of the pieces show.
local function shown(): number
	local count = 0
	for _, screen in screens do
		count += if (screen.instance :: GuiObject).Visible then 1 else 0
	end
	return count
end

local function waitFor(count: number): boolean
	return Stage.waitFor(function()
		return shown() == count
	end, BACK_SECONDS)
end

describe("HandsFull", function()
	it("takes the buttons and the counters away with a beast, and brings them back", function()
		mount()
		expect(shown()).toBe(3)
		carry(1)
		expect(waitFor(0)).toBe(true)
		carry(0)
		expect(waitFor(3)).toBe(true)
	end)

	it("keeps them away while a cart still holds one", function()
		mount()
		carry(2)
		expect(waitFor(0)).toBe(true)
		carry(1)
		task.wait(0.3)
		expect(shown()).toBe(0)
	end)

	it("does not lose them when a beast is lost at once", function()
		mount()
		carry(1)
		carry(0)
		task.wait(0.4)
		expect(shown()).toBe(3)
	end)

	it("starts without them for who carries already", function()
		carry(1)
		mount()
		expect(shown()).toBe(0)
	end)
end)

describe("PanelButtons in the tutorial", function()
	local function isThere(name: string): boolean
		local holder = assert(stage:FindFirstChild(`{name}Holder`, true), "expected the button")
		return (holder :: GuiObject).Visible
	end

	it("has only the menu, first, until the tutorial is over", function()
		mount()
		ShopSteps.pushRaw(harness, { tutorial = { step = 1, goal = "capture" } })
		expect({ isThere("OpenShop"), isThere("IndexButton"), isThere("MoreButton") }).toEqual({
			false,
			false,
			true,
		})
		local menu = stage:FindFirstChild("MoreButtonHolder", true) :: GuiObject
		expect(menu.Position.Y.Offset).toBe(menu.Size.Y.Offset / 2)

		ShopSteps.pushRaw(harness, {}, { "tutorial" })
		expect({ isThere("OpenShop"), isThere("IndexButton"), isThere("MoreButton") }).toEqual({
			true,
			true,
			true,
		})
	end)
end)
