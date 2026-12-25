--!strict
-- Tests for EnergyDrinkButton: the button that buys an Energy Drink and shows the time it has left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
end)

describe("EnergyDrinkButton while a drink runs or is bought", function()
	it("keeps only the time left away from the treadmill", function()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		local onPhone = require(UI.Hud.EnergyDrinkButton).build(layer, ctx)
		local function parts(): (boolean, boolean)
			local buy = onPhone.instance:FindFirstChild("DrinkButton", true) :: GuiObject
			return (onPhone.instance :: GuiObject).Visible, buy.Visible
		end
		pushState({ plot = OWN_PLOT, drinkUntil = harness.clock:now() + 125 })
		stand(false)
		local shownAway, buyAway = parts()
		local timeAway = Probe.shows(onPhone.instance, "2:05")

		-- A phone has no room for it beside Train.
		stand(true)
		local _, buyNear = parts()
		pushState({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		local _, buyTraining = parts()
		onPhone.destroy()

		expect({ shownAway, timeAway }).toEqual({ true, true })
		expect({ buyAway, buyNear, buyTraining }).toEqual({ false, false, true })
	end)
end)

describe("EnergyDrinkButton away from the treadmill", function()
	it("says with its picture what the time is of, which beside its button is on it", function()
		pushState({ plot = OWN_PLOT, drinkUntil = harness.clock:now() + 125 })
		stand(true)
		local picture = screen.instance:FindFirstChild("DrinkIcon", true) :: GuiObject
		expect(picture.Visible).toBe(false)
		stand(false)
		Stage.still(stage)
		expect(picture.Visible).toBe(true)
		-- On a PC, as in the counters beside it: the picture and then the time.
		local caption = screen.instance:FindFirstChild("Caption", true) :: GuiObject
		local pictureEnd = picture.AbsolutePosition.X + picture.AbsoluteSize.X
		expect(caption.AbsolutePosition.X).toBeGreaterThanOrEqual(pictureEnd)
		expect(caption.AbsolutePosition.X - pictureEnd).toBeLessThan(12)
	end)
end)

describe("EnergyDrinkButton and its price", function()
	it("says how many coins are missing, and asks the server once there are enough", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show").mockReturnValue(nil)
		pushState({ plot = OWN_PLOT, coins = 100.5 })
		stand(true)
		Probe.handlers(watch, screen.instance, "DrinkButton").activate(nil)
		expect(show).toHaveBeenCalledWith("Need 1,900 more coins!", "bad")
		expect(ClientHarness.sentNames(harness)).toEqual({})

		pushState({ coins = 5000 })
		stand(true)
		Probe.handlers(watch, screen.instance, "DrinkButton").activate(nil)
		expect(show).toHaveBeenCalledTimes(1)
		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyEnergyDrink" })
	end)

	it("says it once, whatever comes in while the player reads it", function()
		local Toast = require(UI.Primitives.Toast)
		local show = jest.spyOn(Toast, "show").mockReturnValue(nil)
		pushState({ plot = OWN_PLOT, coins = 100 })
		stand(true)
		local press = Probe.handlers(watch, screen.instance, "DrinkButton").activate
		press(nil)
		jest.spyOn(Toast, "isShowing").mockReturnValue(true)
		pushState({ coins = 101 })
		press(nil)
		expect(show).toHaveBeenCalledTimes(1)
	end)

	it("is grey while the player cannot pay it", function()
		local THEMES = require(UI.Theme).ButtonThemes
		local body = screen.instance:FindFirstChild("Body", true) :: Frame
		pushState({ plot = OWN_PLOT, coins = 100 })
		stand(true)
		expect(body.BackgroundColor3).toEqual(THEMES.gray.Outline)
		pushState({ coins = 5000 })
		stand(true)
		expect(body.BackgroundColor3).toEqual(THEMES.cash.Outline)
	end)

	it("does the same with its key, which it shows", function()
		pushState({ plot = OWN_PLOT, coins = 5000 })
		stand(true)
		ClientHarness.press(harness, "Drink")
		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyEnergyDrink" })
		expect(Probe.shows(screen.instance, "G")).toBe(true)
	end)
end)

describe("EnergyDrinkButton and its caption", function()
	it("keeps the badge of its key off it", function()
		pushState({ plot = OWN_PLOT, coins = 5000 })
		stand(true)
		local caption = screen.instance:FindFirstChild("Caption", true) :: GuiObject
		local key = screen.instance:FindFirstChild("KeyHint", true) :: GuiObject
		expect(key.Visible).toBe(true)
		Stage.still(stage)
		local captionEnd = caption.AbsolutePosition.Y + caption.AbsoluteSize.Y
		expect(key.AbsolutePosition.Y).toBeGreaterThanOrEqual(captionEnd)
	end)
end)

describe("EnergyDrinkButton on a phone", function()
	-- The left, top, right and bottom of `object`.
	local function edges(object: GuiObject): (number, number, number, number)
		local from, to = object.AbsolutePosition, object.AbsolutePosition + object.AbsoluteSize
		return from.X, from.Y, to.X, to.Y
	end

	it("goes beside Stop, and its time alone beside the bar of the rebirth", function()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		-- On the own plot: the bar of the rebirth shows there.
		harness.ownPosition = Steps.treadmill
		pushState({ plot = OWN_PLOT, goals = 5, coins = 5000 })
		local prompt = require(UI.Hud.TreadmillPrompt).build(layer, ctx)
		local meter = require(UI.Hud.RebirthMeter).build(layer, ctx)
		local drink = require(UI.Hud.EnergyDrinkButton).build(layer, ctx)
		local training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 }
		pushState({ training = training, drinkUntil = harness.clock:now() + 125 })
		Stage.still(layer)
		local _, _, stopRight, stopBottom = edges(prompt.instance :: GuiObject)
		local left, _, _, bottom = edges(drink.instance :: GuiObject)
		pushState({}, { "training" })
		Stage.still(layer)
		local meterLeft, meterTop, meterRight = edges(meter.instance :: GuiObject)
		local _, awayTop, awayRight = edges(drink.instance :: GuiObject)
		local time = Probe.shows(drink.instance, "2:05")
		-- The picture at the right of the time, as in the counters of that corner.
		local pictureLeft = edges(drink.instance:FindFirstChild("DrinkIcon", true) :: GuiObject)
		local _, _, timeRight = edges(drink.instance:FindFirstChild("Caption", true) :: GuiObject)
		expect(pictureLeft).toBeGreaterThanOrEqual(timeRight)
		-- A beast takes the bar away, and its place is free: the middle is of what the game says.
		pushState(Steps.trip(1))
		ClientHarness.advance(harness, 0.3)
		Stage.still(layer)
		local _, _, carryingRight = edges(drink.instance :: GuiObject)
		for _, screenOf in { prompt, meter, drink } do
			screenOf.destroy()
		end

		expect(left).toBeGreaterThan(stopRight)
		expect(bottom).toBe(stopBottom)
		expect(time).toBe(true)
		expect(awayTop).toBeGreaterThanOrEqual(meterTop)
		expect(awayTop).toBeLessThan(meterTop + 10)
		expect(awayRight).toBeLessThan(meterLeft)
		expect(carryingRight).toBe(meterRight)
	end)
end)
