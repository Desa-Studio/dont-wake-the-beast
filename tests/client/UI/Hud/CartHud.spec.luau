--!strict
-- Tests for CartHud: the cage of the player's cart, taking it out and parking it, and its repair
-- (decision D77).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
local TONES = require(UI.Theme).Colors.Tones
local THEMES = require(UI.Theme).ButtonThemes
-- More than the HUD waits between two looks at where the character stands.
local LOOK = 0.3
-- The middle of plot 1, the local player's own.
local PLOT_1 = WorldLayout.plot(1).origin
local ON_PLOT = Vector3.new(PLOT_1.x, 3, PLOT_1.z)
-- Beside where the cart is parked.
local PARKED = WorldLayout.plot(1).cart
local BY_CART = Vector3.new(PARKED.x + 5, 3, PARKED.z)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screen = require(UI.Hud.CartHud).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

-- The first cart in `mode`, its cage of 100 losing `rate` per second from 1000 s.
local function cart(mode: string, rate: number, repairAt: number?): { [string]: unknown }
	return {
		index = 1,
		slots = 2,
		mode = mode,
		cage = { value = 100, at = 1000, rate = rate },
		cageMax = 100,
		repairAt = repairAt,
	}
end

-- Whether the piece named `name` and everything up to the screen's root is visible.
local function isShown(name: string): boolean
	local root = screen.instance
	if not (root:IsA("GuiObject") and root.Visible) then
		return false
	end
	local piece = root:FindFirstChild(name, true)
	local current: Instance? = piece
	while current and current ~= root do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		current = current.Parent
	end
	return piece ~= nil
end

-- The colors of the fill of the cage bar.
local function cageFill(): ColorSequence
	local bar = screen.instance:FindFirstChild("ProgressBar", true)
	local fill = bar and bar:FindFirstChild("Fill")
	local gradient = fill and fill:FindFirstChildWhichIsA("UIGradient")
	assert(gradient, "expected the fill of the cage bar")
	return gradient.Color
end

describe("CartHud cage", function()
	it("shows the cage of a cart that is out and falls in danger below 30 %", function()
		pushState({ cart = cart("out", 8) })
		local full = Probe.shows(screen.instance, "Cage 100/100")
		local calm = cageFill() == TONES.calm.Fill

		ClientHarness.advance(harness, 9)

		expect(full).toBe(true)
		expect(calm).toBe(true)
		expect(Probe.shows(screen.instance, "Cage 28/100")).toBe(true)
		expect(cageFill() == TONES.danger.Fill).toBe(true)
	end)

	it("falls in danger with seconds to do something when it goes fast", function()
		pushState({ cart = cart("out", 20) })
		expect(cageFill() == TONES.calm.Fill).toBe(true)
		ClientHarness.advance(harness, 1.5)
		expect(Probe.shows(screen.instance, "Cage 70/100")).toBe(true)
		expect(cageFill() == TONES.danger.Fill).toBe(true)
	end)
end)

describe("CartHud cage about to break", function()
	it("trembles while little of the cage is left, and only then", function()
		local function trembles(): boolean
			local bar = screen.instance:FindFirstChild("ProgressBar", true)
			assert(bar and bar:IsA("GuiObject"), "expected the bar of the cage")
			local moved = false
			for _ = 1, 10 do
				harness.frame:Fire(1 / 60)
				moved = moved or math.abs(bar.Rotation) > 0.5
			end
			return moved
		end
		pushState({ cart = cart("out", 8) })
		expect(trembles()).toBe(false)
		ClientHarness.advance(harness, 9)
		expect(trembles()).toBe(true)
		pushState({ cart = cart("out", 0) })
		expect(trembles()).toBe(false)
	end)

	it("shows nothing without a cart", function()
		local before = isShown("CageRow") or isShown("CartButton") or isShown("Broken")
		pushState({ cart = cart("out", 0) })
		local withCart = isShown("CageRow")

		pushState({}, { "cart" })

		expect(before).toBe(false)
		expect(withCart).toBe(true)
		expect(isShown("CageRow") or isShown("CartButton") or isShown("Broken")).toBe(false)
	end)
end)

describe("CartHud buttons", function()
	it("offers Park cart at home and Take cart beside it, and hides them elsewhere", function()
		harness.ownPosition = ON_PLOT
		pushState({ plot = 1, cart = cart("out", 0) })
		local parkShown = isShown("CartButton") and Probe.buttonText(screen.instance, "CartButton")

		Probe.handlers(watch, screen.instance, "CartButton").activate(nil)
		pushState({ cart = cart("parked", 0) })
		local farShown = isShown("CartButton")
		harness.ownPosition = BY_CART
		ClientHarness.advance(harness, LOOK)
		local takeShown = isShown("CartButton") and Probe.buttonText(screen.instance, "CartButton")
		-- Too soon after the first: the second tap of a double one.
		Probe.handlers(watch, screen.instance, "CartButton").activate(nil)
		local afterDoubleTap = ClientHarness.sentNames(harness)
		harness.clock:advance(1)
		Probe.handlers(watch, screen.instance, "CartButton").activate(nil)
		harness.ownPosition = ON_PLOT + Vector3.new(0, 0, -200)
		ClientHarness.advance(harness, LOOK)

		expect(parkShown).toBe("Park cart")
		expect(farShown).toBe(false)
		expect(takeShown).toBe("Take cart")
		expect(afterDoubleTap).toEqual({ "CartPark" })
		expect(ClientHarness.sentNames(harness)).toEqual({ "CartPark", "CartTakeOut" })
		expect(isShown("CartButton")).toBe(false)
	end)

	it("counts down to the repair and offers it for its price when broken", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		pushState({ cart = cart("broken", 0) })
		local waitsForPlot = isShown("Countdown")
		pushState({ cart = cart("broken", 0, 1012) })
		local first = Probe.shows(screen.instance, "Free fix in 12s")

		ClientHarness.advance(harness, 5)
		Probe.handlers(watch, screen.instance, "RepairButton").activate(nil)

		expect(waitsForPlot).toBe(false)
		expect(first).toBe(true)
		expect(Probe.shows(screen.instance, "Free fix in 7s")).toBe(true)
		expect(Probe.buttonText(screen.instance, "RepairButton")).toBe("Fix now (7,500)")
		expect(isShown("CageRow") or isShown("CartButton")).toBe(false)
		expect(ClientHarness.sentNames(harness)).toEqual({ "CartRepair" })
		expect(show.mock.calls).toEqual({ { "Your cart broke!", "bad", true } })
	end)
end)

describe("CartHud of a broken cart", function()
	it("sends its owner home until the countdown starts", function()
		pushState({ cart = cart("broken", 0) })
		local before = isShown("Broken") and Probe.shows(screen.instance, "Go home to fix it")

		pushState({ cart = cart("broken", 0, 1020) })

		expect(before).toBe(true)
		expect(isShown("Broken")).toBe(false)
		expect(isShown("Countdown")).toBe(true)
	end)

	it("offers the repair beside the cart, gray until the player can pay it", function()
		local function outline(): Color3
			local button = screen.instance:FindFirstChild("RepairButton", true)
			local body = button and button:FindFirstChild("Body")
			assert(body and body:IsA("Frame"), "expected the RepairButton")
			return body.BackgroundColor3
		end
		pushState({ plot = 1, coins = 7499, cart = cart("broken", 0, 1020) })
		local away = isShown("RepairButton")
		harness.ownPosition = ON_PLOT
		ClientHarness.advance(harness, LOOK)
		local far = isShown("RepairButton")
		harness.ownPosition = BY_CART
		ClientHarness.advance(harness, LOOK)
		local poor = outline()

		pushState({ coins = 7500 })

		expect({ away, far }).toEqual({ false, false })
		expect(isShown("RepairButton")).toBe(true)
		expect(poor).toEqual(THEMES.gray.Outline)
		expect(outline()).toEqual(THEMES.green.Outline)
	end)
end)

describe("CartHud of the first cart", function()
	it("says what a cart is for when the player gets their first, not to who had one", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		pushState({ carts = 1, cart = cart("parked", 0) })
		pushState({ carts = 2 })
		expect(#show.mock.calls).toBe(0)

		pushState({ carts = 0 }, { "cart" })
		pushState({ carts = 1, cart = cart("parked", 0) })

		expect(show.mock.calls).toEqual({ { "You got a cart! It holds more beasts.", "good" } })
	end)
end)

describe("CartHud on a phone", function()
	it("folds to a tile that says it in a word or a price", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.CartHud).build(layer, ctx)
		harness.ownPosition = ON_PLOT
		pushState({ plot = 1, cart = cart("out", 0) })
		local out = Probe.buttonText(screen.instance, "CartButton")
		pushState({ cart = cart("parked", 0) })
		local parked = Probe.buttonText(screen.instance, "CartButton")
		pushState({ cart = cart("broken", 0) })

		expect({ out, parked }).toEqual({ "Park", "Take" })
		expect(Probe.buttonText(screen.instance, "RepairButton")).toBe("7,500")
	end)
end)

describe("CartHud upkeep", function()
	it("lets go of its pulse when the screen closes", function()
		local Motion = require(UI.Motion)
		harness.ownPosition = BY_CART
		pushState({ plot = 1, cart = cart("parked", 0) })
		local pulsing = Motion.activeCount()

		screen.destroy()

		expect(pulsing).toBe(1)
		expect(Motion.activeCount()).toBe(0)
	end)
end)
