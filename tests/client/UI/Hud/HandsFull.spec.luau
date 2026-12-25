--!strict
-- Tests for HandsFull (spec 007, J2): with a beast on board the buttons and the counters go, and they
-- come back once it is delivered or lost.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- How long the pieces may take to come back (J2-C06), in the time of the tweens.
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
	return Stage.comesWithin(function()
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
		-- Time for them to come back, which must not happen.
		Stage.playOut(BACK_SECONDS)
		expect(shown()).toBe(0)
	end)

	it("does not lose them when a beast is lost at once", function()
		mount()
		carry(1)
		carry(0)
		-- Time for the way out to end and take them, which must not happen.
		Stage.playOut(BACK_SECONDS)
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

local MEADOW = Vector3.new(0, 3, -WorldLayout.biome("Meadow").start - 100)

-- The names of what shows of the buttons and the counters, for a player at `place`.
local function namesAt(place: Vector3): string
	harness.ownPosition = place
	ClientHarness.advance(harness, 0.3)
	Stage.playOut(BACK_SECONDS)
	local names: { string } = {}
	for _, name in { "OpenShop", "IndexButton", "MoreButton" } do
		local holder = assert(stage:FindFirstChild(`{name}Holder`, true), "expected a button")
		if (holder :: GuiObject).Visible then
			table.insert(names, name)
		end
	end
	for _, screen in screens do
		local root = screen.instance :: GuiObject
		if root.Name ~= "PanelButtons" and root.Visible then
			table.insert(names, root.Name)
		end
	end
	return table.concat(names, " ")
end

local function mountOn(size: Vector2)
	local layer = Instance.new("Frame")
	layer.Size = UDim2.fromOffset(size.X, size.Y)
	layer.Parent = stage
	task.wait()
	ShopSteps.pushRaw(harness, { plot = 1 })
	screens = {
		require(UI.Hud.PanelButtons).build(layer, ctx),
		require(UI.Hud.CoinsCounter).build(layer, ctx),
		require(UI.Hud.SpeedCounter).build(layer, ctx),
	}
end

describe("The HUD of a phone out in a biome (spec 011, AA)", function()
	it("keeps only the menu, in the first place, and has all back at the plaza", function()
		mountOn(Vector2.new(832, 395))
		local all = "OpenShop IndexButton MoreButton CoinsCounter SpeedCounter"
		expect(namesAt(Steps.home)).toBe(all)
		expect(namesAt(MEADOW)).toBe("MoreButton")
		local menu = stage:FindFirstChild("MoreButtonHolder", true) :: GuiObject
		expect(menu.Position.X.Offset).toBe(menu.Size.X.Offset / 2)
		expect(namesAt(Vector3.new(0, 3, -30))).toBe(all)
	end)

	it("takes nothing from a bigger screen", function()
		mountOn(Vector2.new(1050, 727))
		expect(namesAt(MEADOW)).toBe("OpenShop IndexButton MoreButton CoinsCounter SpeedCounter")
	end)
end)

describe("The way out to a biome with a phone", function()
	local EDGE = -WorldLayout.biome("Meadow").start

	it("does not flicker for who stands on the line", function()
		mountOn(Vector2.new(832, 395))
		local seen = {}
		for _, past in { 2, 8, 2, -2, -8, -2, 2 } do
			table.insert(seen, namesAt(Vector3.new(0, 3, EDGE - past)) == "MoreButton")
		end
		expect(seen).toEqual({ false, true, true, true, false, false, false })
	end)

	it("lights the menu for the index too while its button is not there", function()
		mountOn(Vector2.new(832, 395))
		local PanelButtons = require(UI.Hud.PanelButtons)
		local menu = assert(stage:FindFirstChild("MoreButton", true), "expected the menu")
		local mark = assert(menu:FindFirstChild("Mark"), "expected its mark") :: GuiObject
		PanelButtons.setMark("Index", true)
		namesAt(Steps.home)
		local atHome = mark.Visible
		namesAt(MEADOW)
		local out = mark.Visible
		namesAt(Steps.home)

		expect({ atHome, out, mark.Visible }).toEqual({ false, true, false })
	end)
end)
