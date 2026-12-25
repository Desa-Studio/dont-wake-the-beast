--!strict
-- Tests for ShopPanel in use: one request per double tap, a refusal that leaves nothing half done,
-- what shows before the shop comes and what the player reads about a pass that starts to work.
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
local ON_SALE = { "SpeedX2", "CoinsSmall", "InstantRepair", "DoubleCoins" }
table.freeze(ON_SALE)
local CART = {
	index = 1,
	slots = 2,
	mode = "parked",
	cage = { value = 100, at = 1000, rate = 0 },
	cageMax = 100,
}
table.freeze(CART)

-- Nothing has an id: the buttons say TEST, whatever ids the game's own shop has.
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return FakeShop.configWith({})
end)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch
-- The toasts asked for, as "tone: text".
local toasts: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	toasts = {}
	jest.spyOn(require(UI.Primitives.Toast), "show")
		.mockImplementation(function(text: string, tone: string)
			table.insert(toasts, `{tone}: {text}`)
		end)
	screen = require(UI.Panels.ShopPanel).build(stage, ctx)
	ctx.PanelControls.open("Shop")
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function row(key: string): Instance
	return assert(screen.instance:FindFirstChild(`{key}Row`, true), `expected the row of {key}`)
end

-- Every id is 0: what is for sale is a pretend purchase.
local function tap(key: string)
	Probe.handlers(watch, row(key), "TestButton").activate(nil)
end

describe("ShopPanel requests", function()
	it("sends one request for a double tap", function()
		ShopSteps.push(harness, { forSale = ON_SALE })

		tap("Speed")
		ClientHarness.advance(harness, 0.1)
		tap("Speed")
		expect(#harness.sent).toBe(1)

		-- Still the same double tap when it falls on the row beside.
		tap("CoinsSmall")
		expect(#harness.sent).toBe(1)

		ClientHarness.advance(harness, 1)
		tap("CoinsSmall")
		expect(#harness.sent).toBe(2)
	end)

	it("lets the player try again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "BuyProduct", "busy")
		ShopSteps.push(harness, { forSale = ON_SALE })

		tap("Speed")
		-- On the same button, which keeps the focus.
		expect(Probe.buttonText(row("Speed"), "TestButton")).toBe("Opening…")
		expect(Probe.isEnabled(row("Speed"), "TestButton")).toBe(false)
		answer()

		expect(toasts).toEqual({ "bad: Finish your other purchase first." })
		expect(Probe.isEnabled(row("Speed"), "TestButton")).toBe(true)
		ClientHarness.advance(harness, 1)
		tap("Speed")
		expect(#harness.sent).toBe(2)
	end)
end)

describe("ShopPanel state", function()
	it("shows it is loading before the state arrives", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)
		-- No amount and no button that may be false.
		for _, text in { "+1,000 coins", "x2 Speed", "Coming soon" } do
			expect(Probe.shows(screen.instance, text)).toBe(false)
		end

		ShopSteps.push(harness, {})

		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(Probe.shows(row("Speed"), "x2 Speed")).toBe(true)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		ShopSteps.push(harness, { step = 0 / 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)

		ShopSteps.push(harness, { step = 1, forSale = ON_SALE })
		ShopSteps.push(harness, { passes = "all", step = 99 })
		ShopSteps.pushRaw(harness, { shop = {}, uncollected = { rate = 0 / 0 } })
		task.wait()
		expect(Probe.buttonText(row("Speed"), "BuyButton")).toBe("Coming soon")
		expect(Probe.shows(row("Speed"), "x4 Speed")).toBe(true)
		expect(Probe.shows(row("CoinsSmall"), "+1,000 coins")).toBe(true)
	end)

	it("says that the shop opens soon while nothing is for sale", function()
		ShopSteps.push(harness, {})
		expect(Probe.shows(screen.instance, "Opening soon!")).toBe(true)

		ShopSteps.push(harness, { forSale = { "CoinsSmall" } })
		expect(Probe.shows(screen.instance, "Opening soon!")).toBe(false)
	end)
end)

describe("ShopPanel and the cart", function()
	it("does not sell a repair to a player without a cart", function()
		ShopSteps.push(harness, { forSale = ON_SALE })

		expect(Probe.shows(row("InstantRepair"), "Needs a cart")).toBe(true)
		expect(Probe.isEnabled(row("InstantRepair"), "BuyButton")).toBe(false)
		expect(Probe.shows(row("InstantRepair"), "TEST")).toBe(false)

		ShopSteps.pushRaw(harness, { cart = CART })
		expect(Probe.shows(row("InstantRepair"), "TEST")).toBe(true)
	end)
end)

describe("ShopPanel and the passes", function()
	it("tells the player that a pass they bought works, whatever panel is open", function()
		ctx.PanelControls.close()
		ShopSteps.push(harness, { forSale = ON_SALE, pending = { "DoubleCoins" } })
		expect(toasts).toEqual({})

		ShopSteps.push(harness, { forSale = ON_SALE, passes = { "DoubleCoins" } })
		ShopSteps.push(harness, { forSale = ON_SALE, passes = { "DoubleCoins" }, step = 1 })

		expect(toasts).toEqual({ "good: 2x Coins is on!" })
	end)

	it("tells of one bought with the button of Roblox, which is never pending", function()
		ShopSteps.push(harness, { forSale = ON_SALE })
		ShopSteps.push(harness, { forSale = ON_SALE, passes = { "Vip" } })

		expect(toasts).toEqual({ "good: VIP is on!" })
	end)

	it("says nothing of the passes the player came with", function()
		-- The first read of a pass may come after the shop.
		ShopSteps.push(harness, { passes = { "Vip" }, unread = { "DoubleCoins" } })
		ShopSteps.push(harness, { passes = { "Vip", "DoubleCoins" } })

		expect(toasts).toEqual({})
	end)
end)
