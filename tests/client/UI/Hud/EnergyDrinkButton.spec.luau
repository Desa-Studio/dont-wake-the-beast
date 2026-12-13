--!strict
-- Tests for EnergyDrinkButton: the button that buys an Energy Drink and shows the time it has left.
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
local OWN_PLOT = 1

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
	screen = require(UI.Hud.EnergyDrinkButton).build(stage, ctx)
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

-- Moves the local character onto its own treadmill, or far from it, and lets the button look.
local function stand(onTreadmill: boolean)
	local center = WorldLayout.plot(OWN_PLOT).treadmill
	harness.ownPosition = if onTreadmill then Vector3.new(center.x, 3, center.z) else harness.here
	ClientHarness.advance(harness, require(UI.Theme).Progress.CheckSeconds)
end

local function isShown(): boolean
	return (screen.instance :: GuiObject).Visible
end

describe("EnergyDrinkButton", function()
	it("shows the price without a drink and the time left with one", function()
		pushState({ plot = OWN_PLOT, rebirths = 0 })
		stand(true)
		local price = Probe.texts(screen.instance)

		pushState({ drinkUntil = harness.clock:now() + 125 })
		local timeLeft = Probe.texts(screen.instance)
		ClientHarness.advance(harness, 61)

		expect(table.find(price, "Energy Drink")).never.toBeNil()
		expect(table.find(price, "2,000")).never.toBeNil()
		expect(table.find(timeLeft, "2:05")).never.toBeNil()
		expect(Probe.shows(screen.instance, "1:04")).toBe(true)
	end)

	it(
		"shows near the own treadmill, while training or with a drink, and hides elsewhere",
		function()
			pushState({ plot = OWN_PLOT })
			stand(true)
			local near = isShown()
			stand(false)
			local away = isShown()

			pushState({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
			local training = isShown()
			pushState({}, { "training" })
			pushState({ drinkUntil = harness.clock:now() + 30 })
			local drinking = isShown()
			ClientHarness.advance(harness, 31)

			expect({ near, away, training, drinking }).toEqual({ true, false, true, true })
			expect(isShown()).toBe(false)
		end
	)

	it("asks the server for a drink and greys out while the player cannot pay it", function()
		pushState({ plot = OWN_PLOT, coins = 1999 })
		stand(true)
		local broke = Probe.isEnabled(screen.instance, "DrinkButton")
		pushState({ coins = 5000 })
		stand(true)

		Probe.handlers(watch, screen.instance, "DrinkButton").activate(nil)

		expect(broke).toBe(false)
		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyEnergyDrink" })
	end)
end)
