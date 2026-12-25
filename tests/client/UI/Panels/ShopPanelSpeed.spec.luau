--!strict
-- Tests for ShopPanel, the one row of the Speed ladder: it sells the step after the one the player has
-- and says what they train at, in each of its states (decision D139 and scenario E17).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local ROBUX = utf8.char(0xE002)
-- What exists in Roblox in these tests, and its price; the other steps are for sale without an id.
local IDS: { [string]: number } = { SpeedX2 = 101, SpeedX8 = 103 }
table.freeze(IDS)
local PRICES = table.freeze({ [101] = 5, [103] = 24 })
local ON_SALE = { "SpeedX2", "SpeedX4", "SpeedX8", "SpeedX16", "SpeedX256" }
table.freeze(ON_SALE)

jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return ShopSteps.configWith(IDS)
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.priceOf = function(id: number): number?
		return PRICES[id]
	end
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screen = require(UI.Panels.ShopPanel).build(stage, ctx)
	ctx.PanelControls.open("Shop")
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function row(): Instance
	return assert(screen.instance:FindFirstChild("SpeedRow", true), "expected the row of the Speed")
end

local function shows(text: string): boolean
	return Probe.shows(row(), text)
end

-- What the button says and whether it can be pressed.
local function button(name: string?): { unknown }
	local which = name or "BuyButton"
	return { Probe.buttonText(row(), which), Probe.isEnabled(row(), which) }
end

local function tap(name: string?)
	Probe.handlers(watch, row(), name or "BuyButton").activate(nil)
end

-- How many steps of the track are lit.
local function lit(): number
	local count = 0
	for _, piece in row():GetDescendants() do
		if piece.Name == "Lit" and piece:IsA("GuiObject") and piece.Visible then
			count += 1
		end
	end
	return count
end

local function waits(key: string)
	ClientHarness.notice(harness, { kind = "purchase", key = key, outcome = "waiting" })
end

describe("The Speed row on sale", function()
	it("sells x2 to a player without any step", function()
		ShopSteps.push(harness, { forSale = ON_SALE })

		expect(shows("x2 Speed")).toBe(true)
		expect(shows("Train 2x faster, forever")).toBe(true)
		expect(button()).toEqual({ `{ROBUX} 5`, true } :: { unknown })
		expect(lit()).toBe(0)
		tap()
		expect(harness.sent[1].args).toEqual({ key = "SpeedX2" })
	end)

	it("sells the step after the one the player has and says what they train at", function()
		ShopSteps.push(harness, { step = 2, forSale = ON_SALE })

		expect(shows("x8 Speed")).toBe(true)
		expect(shows("Train x4 → x8, forever")).toBe(true)
		expect(Probe.shows(screen.instance, "You train at x4")).toBe(true)
		expect(button()).toEqual({ `{ROBUX} 24`, true } :: { unknown })
		expect(lit()).toBe(2)
		tap()
		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyProduct" })
		expect(harness.sent[1].args).toEqual({ key = "SpeedX8" })
	end)
end)

describe("The Speed row when a step arrives", function()
	it("goes on to the next step, in the same row, when one arrives", function()
		ShopSteps.push(harness, { forSale = ON_SALE })
		local before = row()
		ShopSteps.push(harness, { step = 2, forSale = ON_SALE })

		expect(row() == before).toBe(true)
		expect(shows("x2 Speed")).toBe(false)
		expect(shows("x8 Speed")).toBe(true)
		for _, key in { "SpeedX2", "SpeedX4", "SpeedX8" } do
			expect(screen.instance:FindFirstChild(`{key}Row`, true)).toBeNil()
		end
	end)

	it("sells the last step and then says there is no more", function()
		ShopSteps.push(harness, { step = 7, forSale = ON_SALE })
		expect(shows("Train x128 → x256, forever")).toBe(true)
		tap("TestButton")
		expect(harness.sent[1].args).toEqual({ key = "SpeedX256" })

		ShopSteps.push(harness, { step = 8, forSale = ON_SALE })
		expect(shows("x256 Speed")).toBe(true)
		expect(shows("Top speed, forever!")).toBe(true)
		expect(button()).toEqual({ "MAX", false } :: { unknown })
		expect(lit()).toBe(8)
		tap()
		expect(#harness.sent).toBe(1)
	end)
end)

describe("The Speed row without a price", function()
	it("still sells and says where the price is", function()
		harness.priceOf = function(): number?
			return nil
		end
		ShopSteps.push(harness, { forSale = ON_SALE })
		local isTold = Stage.waitFor(function(): boolean
			return shows("Tap Buy to see the price!")
		end)

		expect(button()).toEqual({ "Buy", true } :: { unknown })
		expect(isTold).toBe(true)
	end)

	it("marks a pretend purchase as TEST", function()
		ShopSteps.push(harness, { step = 1, forSale = ON_SALE })

		expect(shows("x4 Speed")).toBe(true)
		expect(button("TestButton")).toEqual({ "TEST", true } :: { unknown })
	end)

	it("says Coming soon while the next step is not for sale", function()
		ShopSteps.push(harness, { step = 4, forSale = ON_SALE })

		expect(shows("x32 Speed")).toBe(true)
		expect(shows("Train x16 → x32, forever")).toBe(true)
		expect(button()).toEqual({ "Coming soon", false } :: { unknown })
	end)
end)

describe("The Speed row with a paid step that waits", function()
	it("says so until the step arrives", function()
		ShopSteps.push(harness, { forSale = ON_SALE })
		waits("SpeedX8")
		waits("SpeedX4")
		expect(shows("x4 is paid! Get this first.")).toBe(true)
		expect(button()).toEqual({ `{ROBUX} 5`, true } :: { unknown })

		ShopSteps.push(harness, { step = 2, forSale = ON_SALE })
		expect(shows("x8 is paid! Get this first.")).toBe(false)
		ShopSteps.push(harness, { step = 3, forSale = ON_SALE })
		expect(shows("x8 is paid! Get this first.")).toBe(false)
	end)

	it("says nothing of what is no step", function()
		ShopSteps.push(harness, { forSale = ON_SALE })
		waits("CalmRefill")

		for _, text in Probe.texts(row()) do
			expect(text).never.toContain("is paid")
		end
	end)
end)
