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
		expect(Probe.shows(feeder, "+10% coins")).toBe(true)
		expect(Probe.buttonText(feeder, "BuyButton")).toBe("Buy 900")
		expect(Probe.shows(row("SoftGrip"), "Soft Grip")).toBe(true)
		expect(Probe.buttonText(row("Pen"), "BuyButton")).toBe("Buy 400")
	end)

	it("greys out what the player cannot pay and shows MAX at the top level", function()
		pushState({ upgrades = LEVELS, coins = 200 })

		expect(Probe.isEnabled(row("SoftGrip"), "BuyButton")).toBe(true)
		expect(Probe.isEnabled(row("Pen"), "BuyButton")).toBe(false)
		expect(Probe.buttonText(row("CalmKit"), "BuyButton")).toBe("MAX")
		-- At the top level there is no next level to describe.
		expect(Probe.shows(row("CalmKit"), "+1 Calm charge")).toBe(false)
		expect(Probe.isEnabled(row("CalmKit"), "BuyButton")).toBe(false)

		pushState({ coins = 400 })
		expect(Probe.isEnabled(row("Pen"), "BuyButton")).toBe(true)
	end)

	it("shows Needs a cart for Cage and Suspension", function()
		pushState({ upgrades = LEVELS, coins = 100000 })

		for _, name in { "Cage", "Suspension" } do
			expect(Probe.buttonText(row(name), "BuyButton")).toBe("Needs a cart")
			expect(Probe.isEnabled(row(name), "BuyButton")).toBe(false)
		end
	end)

	it("Buy sends BuyUpgrade", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		Probe.handlers(watch, row("Feeder"), "BuyButton").activate(nil)

		expect(harness.sent[1]).toEqual(expect.objectContaining({ name = "BuyUpgrade" }))
		expect(harness.sent[1].args).toEqual({ name = "Feeder" })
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
