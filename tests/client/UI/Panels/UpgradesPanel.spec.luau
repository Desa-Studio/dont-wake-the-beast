--!strict
-- Tests for UpgradesPanel: the panel of the upgrades bought with coins, with level, effect and price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
-- Feeder at 2 of 5 (next level 900), Calm Kit at its top level, the rest at 0.
local LEVELS =
	table.freeze({ Pen = 0, Feeder = 2, CalmKit = 3, SoftGrip = 0, Cage = 0, Suspension = 0 })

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
	screen = require(UI.Panels.UpgradesPanel).build(stage, ctx)
	ctx.PanelControls.open("Upgrades")
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

local function row(name: string): Instance
	return assert(screen.instance:FindFirstChild(`{name}Row`, true), `expected the row of {name}`)
end

describe("UpgradesPanel", function()
	it("shows level, next effect and price of each upgrade", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		local feeder = row("Feeder")
		expect(Probe.shows(feeder, "Feeder")).toBe(true)
		expect(Probe.shows(feeder, "Lv 2/5")).toBe(true)
		-- What the next level changes, before and after.
		expect(Probe.shows(feeder, "+20% → +30% coins")).toBe(true)
		expect(Probe.buttonText(feeder, "BuyButton")).toBe("900")
		expect(Probe.shows(row("SoftGrip"), "Soft Grip")).toBe(true)
		expect(Probe.buttonText(row("Pen"), "BuyButton")).toBe("400")
	end)

	it("shows MAX and what it gives at the top level", function()
		pushState({ upgrades = LEVELS, coins = 200 })

		expect(Probe.buttonText(row("CalmKit"), "BuyButton")).toBe("MAX")
		expect(Probe.shows(row("CalmKit"), "5 Calm charges")).toBe(true)
		expect(Probe.isEnabled(row("CalmKit"), "BuyButton")).toBe(false)
	end)

	it("says how many coins are missing", function()
		pushState({ upgrades = LEVELS, coins = 250 })
		expect(Probe.shows(row("Pen"), "Need 150 more")).toBe(true)
		expect(Probe.shows(row("SoftGrip"), "Need 0 more")).toBe(false)

		-- The button is not dead: it explains, and asks the server for nothing.
		expect(Probe.isEnabled(row("Pen"), "BuyButton")).toBe(true)
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		Probe.handlers(watch, row("Pen"), "BuyButton").activate(nil)
		expect(harness.sent).toEqual({})
		expect(show.mock.calls).toEqual({ { "Need 150 more coins!", "bad" } })

		pushState({ coins = 400 })
		expect(Probe.shows(row("Pen"), "Need 150 more")).toBe(false)
	end)
end)

describe("UpgradesPanel without a cart", function()
	it("shows Needs a cart for Cage and Suspension, and which rebirth gives it", function()
		pushState({ upgrades = LEVELS, coins = 100000 })

		for _, name in { "Cage", "Suspension" } do
			expect(Probe.buttonText(row(name), "BuyButton")).toBe("Needs a cart")
			expect(Probe.isEnabled(row(name), "BuyButton")).toBe(false)
			expect(Probe.shows(row(name), "Cart at rebirth 2")).toBe(true)
		end
	end)

	it("Buy sends BuyUpgrade", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		Probe.handlers(watch, row("Feeder"), "BuyButton").activate(nil)

		expect(harness.sent[1]).toEqual(expect.objectContaining({ name = "BuyUpgrade" }))
		expect(harness.sent[1].args).toEqual({ name = "Feeder" })
	end)
end)

local function press(name: string)
	Probe.handlers(watch, row(name), "BuyButton").activate(nil)
end

describe("UpgradesPanel requests", function()
	it("says nothing at the second tap of the press that bought", function()
		pushState({ upgrades = LEVELS, coins = 400 })
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		press("Pen")
		pushState({ coins = 0 })

		ClientHarness.advance(harness, 0.2)
		press("Pen")
		expect(#show.mock.calls).toBe(0)
		ClientHarness.advance(harness, 0.2)
		press("Pen")
		expect(#show.mock.calls).toBe(1)
	end)

	it("gives the button back when the server never answers", function()
		harness.answers.BuyUpgrade = function(): unknown
			return coroutine.yield()
		end
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		expect(Probe.isEnabled(row("Feeder"), "BuyButton")).toBe(false)
		ClientHarness.advance(harness, 8.1)
		expect(Probe.isEnabled(row("Feeder"), "BuyButton")).toBe(true)
	end)
end)

describe("UpgradesPanel double taps", function()
	it("sends one request for a double tap", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		ClientHarness.advance(harness, 0.1)
		press("Feeder")
		expect(#harness.sent).toBe(1)

		-- Another one is not the same tap.
		press("SoftGrip")
		ClientHarness.advance(harness, 1)
		press("Feeder")
		expect(#harness.sent).toBe(3)
	end)

	it("lets the player try again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "too_soon")
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		expect(Probe.isEnabled(row("Feeder"), "BuyButton")).toBe(false)
		expect(Probe.isEnabled(row("SoftGrip"), "BuyButton")).toBe(true)
		answer()

		expect(Probe.isEnabled(row("Feeder"), "BuyButton")).toBe(true)
		ClientHarness.advance(harness, 1)
		press("Feeder")
		expect(#harness.sent).toBe(2)
	end)
end)

describe("UpgradesPanel state", function()
	it("shows it is loading before the state arrives", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)
		expect(Probe.shows(screen.instance, "Feeder")).toBe(false)

		pushState({ upgrades = LEVELS, coins = 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(Probe.shows(screen.instance, "Feeder")).toBe(true)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		pushState({ upgrades = {}, coins = 0 / 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)

		pushState({ upgrades = LEVELS, coins = 5000 })
		pushState({ upgrades = { Feeder = 0 / 0 }, coins = {} })
		expect(Probe.shows(row("Feeder"), "Lv 2/5")).toBe(true)
		expect(Probe.buttonText(row("Feeder"), "BuyButton")).toBe("900")
	end)
end)

describe("UpgradesPanel with a cart", function()
	it("sells Cage and Suspension to a player who has one", function()
		pushState({ upgrades = LEVELS, coins = 1000000 })
		local before = Probe.isEnabled(row("Cage"), "BuyButton")

		pushState({
			cart = {
				index = 1,
				slots = 2,
				mode = "parked",
				cage = { value = 100, at = 1000, rate = 0 },
				cageMax = 100,
			},
		})

		expect(before).toBe(false)
		for _, name in { "Cage", "Suspension" } do
			expect(Probe.isEnabled(row(name), "BuyButton")).toBe(true)
		end
	end)
end)
