--!strict
-- Tests for ShopPanel, what waits: a pass Roblox has to confirm or was not read yet, and a price
-- that does not come; and that a panel taken down follows nothing. Each starts from the state key the
-- server publishes and ends in the row the player sees.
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
local PRICE = `{utf8.char(0xE002)} 299`
local CONFIRMING = "Roblox is checking. Hang on!"
local LATE = "Tap Buy to see the price!"

jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return ShopSteps.configWith({ SpeedX2 = 101, DoubleCoins = 201, Vip = 202 })
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch
-- What followed each signal before the panel was built.
local before: { [string]: number }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	harness.priceOf = function(): number?
		return 299
	end
	ctx = ClientHarness.boot(harness)
	local Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
	stage = Stage.mount()
	watch = Probe.watch()
	before = ShopSteps.followers(ctx)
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

-- What the button of `key` says and whether it can be pressed.
local function button(key: string): (string, boolean)
	return Probe.buttonText(row(key), "BuyButton"), Probe.isEnabled(row(key), "BuyButton")
end

describe("ShopPanel with a pass Roblox has to confirm", function()
	it("says so, sells nothing meanwhile and turns active by itself", function()
		local onSale = { "DoubleCoins", "Vip" }
		ShopSteps.push(harness, { forSale = onSale, pending = { "DoubleCoins" } })

		expect({ button("DoubleCoins") }).toEqual({ "Confirming…", false } :: { unknown })
		expect(Probe.shows(row("DoubleCoins"), CONFIRMING)).toBe(true)
		expect(Probe.shows(row("DoubleCoins"), PRICE)).toBe(false)
		expect({ button("Vip") }).toEqual({ PRICE, true } :: { unknown })
		Probe.handlers(watch, row("DoubleCoins"), "BuyButton").activate(nil)
		expect(harness.sent).toEqual({})

		ShopSteps.push(harness, { forSale = onSale, passes = { "DoubleCoins" } })
		expect({ button("DoubleCoins") }).toEqual({ "Active", false } :: { unknown })
		expect(Probe.shows(row("DoubleCoins"), CONFIRMING)).toBe(false)
	end)

	it("sells it again when Roblox never confirmed it", function()
		ShopSteps.push(harness, { forSale = { "Vip" }, pending = { "Vip" } })
		ShopSteps.push(harness, { forSale = { "Vip" } })

		expect({ button("Vip") }).toEqual({ PRICE, true } :: { unknown })
		expect(Probe.shows(row("Vip"), CONFIRMING)).toBe(false)
	end)

	it("confirms before it says that the pass is not read", function()
		ShopSteps.push(harness, { forSale = { "Vip" }, pending = { "Vip" }, unread = { "Vip" } })

		expect((button("Vip"))).toBe("Confirming…")
	end)
end)

describe("ShopPanel with a pass that was not read yet", function()
	it("shows Loading and no price until it is known", function()
		local onSale = { "SpeedX2", "DoubleCoins", "Vip" }
		ShopSteps.push(harness, { forSale = onSale, unread = { "DoubleCoins", "Vip" } })

		for _, key in { "DoubleCoins", "Vip" } do
			expect({ button(key) }).toEqual({ "Loading…", false } :: { unknown })
			expect(Probe.shows(row(key), PRICE)).toBe(false)
		end
		expect({ button("Speed") }).toEqual({ PRICE, true } :: { unknown })

		ShopSteps.push(harness, { forSale = onSale, passes = { "DoubleCoins" } })
		expect((button("DoubleCoins"))).toBe("Active")
		expect({ button("Vip") }).toEqual({ PRICE, true } :: { unknown })
	end)
end)

describe("ShopPanel with a price that does not come", function()
	it("still sells and says where the price is", function()
		local isAway = true
		harness.priceOf = function(): number?
			while isAway do
				task.wait()
			end
			return 299
		end
		ShopSteps.push(harness, { step = 8, forSale = { "DoubleCoins", "SpeedX256" } })
		expect({ button("DoubleCoins") }).toEqual({ "Buy", true } :: { unknown })
		expect(Probe.shows(row("DoubleCoins"), LATE)).toBe(false)

		local isTold = Stage.waitFor(function(): boolean
			return Probe.shows(row("DoubleCoins"), LATE)
		end)
		expect(isTold).toBe(true)
		expect({ button("DoubleCoins") }).toEqual({ "Buy", true } :: { unknown })
		-- What the pass does is still there to read.
		expect(Probe.shows(row("DoubleCoins"), "Your pen makes double coins")).toBe(true)
		-- What the player has needs no price.
		expect(Probe.shows(row("Speed"), LATE)).toBe(false)

		isAway = false
		Stage.waitFor(function(): boolean
			return (button("DoubleCoins")) == PRICE
		end)
		expect({ button("DoubleCoins") }).toEqual({ PRICE, true } :: { unknown })
		expect(Probe.shows(row("DoubleCoins"), LATE)).toBe(false)
	end)
end)

describe("ShopPanel taken down", function()
	it("leaves nothing connected and says nothing more", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		-- A row that pulses, one with the button of a pretend purchase and a repaint on its way.
		ShopSteps.push(harness, { forSale = { "SpeedX2", "CoinsSmall" } })
		ShopSteps.pushRaw(harness, { uncollected = { value = 0, at = 1000, rate = 25 } })
		expect(ShopSteps.followers(ctx)).never.toEqual(before)

		screen.destroy()

		expect(ShopSteps.followers(ctx)).toEqual(before)
		expect(require(UI.Motion).activeCount()).toBe(0)
		expect(#stage:GetChildren()).toBe(0)
		ctx.ShopControls.Refused:Fire("busy")
		ClientHarness.notice(harness, { kind = "purchase", key = "SpeedX2", outcome = "granted" })
		task.wait()
		expect(show).never.toHaveBeenCalled()
	end)
end)
