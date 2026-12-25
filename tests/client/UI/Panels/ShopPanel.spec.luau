--!strict
-- Tests for ShopPanel: what the shop offers in each state, what a tap asks for and what the player
-- reads about a purchase (scenario E17 and decision D85).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ShopRules = require(ReplicatedStorage.Shared.Rules.ShopRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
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
-- The sign of the Robux, which Roblox draws in any font.
local ROBUX = utf8.char(0xE002)
-- What exists in Roblox in these tests, and its price; CoinsMedium is for sale without an id.
local IDS: { [string]: number } = { SpeedX2 = 101, CoinsSmall = 104, DoubleCoins = 201 }
table.freeze(IDS)
local PRICES = table.freeze({ [101] = 99, [104] = 49, [201] = 299 })
local ON_SALE = { "SpeedX2", "CoinsSmall", "CoinsMedium", "DoubleCoins" }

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
-- Set by a test whose fake server holds its answer; afterEach lets it go.
local released = true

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
	released = true
end)

afterEach(function()
	released = true
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function row(key: string): Instance
	return assert(screen.instance:FindFirstChild(`{key}Row`, true), `expected the row of {key}`)
end

local function tap(key: string, button: string?)
	Probe.handlers(watch, row(key), button or "BuyButton").activate(nil)
end

-- Whether the badge `name` shows over the picture of `key`.
local function hasBadge(key: string, name: string): boolean
	local badge = row(key):FindFirstChild(`{name}Badge`, true)
	assert(badge and badge:IsA("GuiObject"), `expected a {name} badge`)
	return badge.Visible
end

-- Every row of the panel, by what it sells.
local function keys(): { string }
	local found = {}
	for _, key in Shop.ProductKeys do
		if key ~= "SecondChance" and ShopRules.stepOf(key) == nil then
			table.insert(found, key :: string)
		end
	end
	-- One row for the whole ladder.
	table.insert(found, "Speed")
	table.insert(found, "DoubleCoins")
	table.insert(found, "AutoCollect")
	return found
end

describe("ShopPanel before anything is for sale", function()
	it("shows Coming soon and no action while nothing is for sale", function()
		ShopSteps.push(harness, {})

		for _, key in keys() do
			expect(Probe.buttonText(row(key), "BuyButton")).toBe("Coming soon")
			expect(Probe.isEnabled(row(key), "BuyButton")).toBe(false)
			tap(key)
		end
		expect(harness.sent).toEqual({})
		expect(Probe.shows(row("Speed"), "x2 Speed")).toBe(true)
		expect(Probe.shows(row("Speed"), "Train 2x faster, forever")).toBe(true)
	end)

	it("has no row for the Second Chance, which is offered in its window", function()
		expect(screen.instance:FindFirstChild("SecondChanceRow", true)).toBeNil()
	end)
end)

describe("ShopPanel on sale", function()
	it("says what 2x Coins does with the coins of the player", function()
		local plain = "Your pen makes double coins"
		ShopSteps.push(harness, { forSale = ON_SALE })
		expect(Probe.shows(row("DoubleCoins"), plain)).toBe(true)

		-- A delivery with the shop open.
		ShopSteps.pushRaw(harness, { uncollected = { value = 0, at = 1000, rate = 8.8 } })
		task.wait()
		expect(Probe.shows(row("DoubleCoins"), "Your pen: 8.8/s → 17/s")).toBe(true)
		ShopSteps.pushRaw(harness, { uncollected = { value = 0, at = 1000, rate = 12500 } })
		task.wait()
		expect(Probe.shows(row("DoubleCoins"), "Your pen: 12.5K/s → 25K/s")).toBe(true)

		for _, field in { "passes", "pending", "unread" } do
			ShopSteps.push(harness, { forSale = ON_SALE, [field] = { "DoubleCoins" } })
			expect(Probe.shows(row("DoubleCoins"), plain)).toBe(true)
		end
	end)

	it("shows an owned pass as active", function()
		ShopSteps.push(harness, { passes = { "DoubleCoins" }, forSale = ON_SALE })

		expect(Probe.buttonText(row("DoubleCoins"), "BuyButton")).toBe("Active")
		expect(Probe.isEnabled(row("DoubleCoins"), "BuyButton")).toBe(false)
		expect(hasBadge("DoubleCoins", "Check")).toBe(true)
		expect(hasBadge("AutoCollect", "Check")).toBe(false)
	end)
end)

describe("ShopPanel buying", function()
	it("sells a pass whose price has not come", function()
		harness.priceOf = nil
		ShopSteps.push(harness, { forSale = { "DoubleCoins" } })

		expect(Probe.buttonText(row("DoubleCoins"), "BuyButton")).toBe("Buy")
		tap("DoubleCoins")

		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyPass" })
	end)

	it("marks a pretend purchase as TEST, never as a price", function()
		ShopSteps.push(harness, { forSale = ON_SALE })

		expect(Probe.buttonText(row("CoinsMedium"), "TestButton")).toBe("TEST")
		expect(Probe.shows(row("CoinsMedium"), "TEST")).toBe(true)
		expect(Probe.shows(row("CoinsSmall"), "TEST")).toBe(false)
		tap("CoinsMedium", "TestButton")
		expect(harness.sent[1].args).toEqual({ key = "CoinsMedium" })

		ShopSteps.push(harness, {})
		expect(Probe.shows(row("CoinsMedium"), "TEST")).toBe(false)
		expect(Probe.shows(row("CoinsMedium"), "Coming soon")).toBe(true)
	end)

	it("says it is opening while the server answers, and only on that row", function()
		released = false
		harness.answers.BuyProduct = function(): unknown
			while not released do
				task.wait()
			end
			return Result.ok(true)
		end
		ShopSteps.push(harness, { forSale = ON_SALE })

		tap("Speed")
		tap("Speed")
		expect(Probe.buttonText(row("Speed"), "BuyButton")).toBe("Opening…")
		expect(Probe.buttonText(row("CoinsSmall"), "BuyButton")).toBe(`{ROBUX} 49`)
		ctx.PanelControls.close()
		released = true
		Stage.waitFor(function(): boolean
			return Probe.buttonText(row("Speed"), "BuyButton") ~= "Opening…"
		end)

		expect(#harness.sent).toBe(1)
		expect(Probe.buttonText(row("Speed"), "BuyButton")).toBe(`{ROBUX} 99`)
	end)
end)

describe("ShopPanel coins and helpers", function()
	it("shows what a pack pays now", function()
		ShopSteps.push(harness, {})
		expect(Probe.shows(row("CoinsSmall"), "+1,000 coins")).toBe(true)

		ShopSteps.pushRaw(
			harness,
			{ uncollected = { value = 0, at = 1000, rate = 25 }, rebirths = 0 }
		)
		task.wait()
		expect(Probe.shows(row("CoinsSmall"), "+2,000 coins")).toBe(true)

		ShopSteps.pushRaw(harness, { rebirths = 1 })
		expect(Probe.shows(row("CoinsSmall"), "+7,500 coins")).toBe(true)
		expect(Probe.shows(screen.instance, "Coins reset when you rebirth.")).toBe(true)
	end)

	it("shows the saved Second Chances", function()
		ShopSteps.push(harness, { secondChances = 2 })
		expect(Probe.shows(screen.instance, "Second Chance saved: 2")).toBe(true)

		ShopSteps.push(harness, { secondChances = 0 })
		for _, text in Probe.texts(screen.instance) do
			expect(text).never.toContain("Second Chance")
		end
	end)
end)

describe("ShopPanel messages", function()
	it("tells the player what they got", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		ctx.PanelControls.close()
		local notices: { { key: string, outcome: string, coins: number? } } = {
			{ key = "SpeedX2", outcome = "granted" },
			{ key = "CoinsSmall", outcome = "granted", coins = 7500 },
			{ key = "CalmRefill", outcome = "granted" },
			{ key = "InstantRepair", outcome = "granted" },
			{ key = "CalmRefill", outcome = "coins", coins = 400 },
			{ key = "SecondChance", outcome = "saved" },
			{ key = "SecondChance", outcome = "rescued" },
			{ key = "SecondChance", outcome = "first" },
			{ key = "SpeedX8", outcome = "waiting" },
			-- Something a newer server sells and this client does not know.
			{ key = "Jetpack", outcome = "granted" },
		}
		for _, notice in notices do
			ClientHarness.notice(harness, {
				kind = "purchase",
				key = notice.key,
				outcome = notice.outcome,
				coins = notice.coins,
			})
		end

		expect(show.mock.calls).toEqual({
			{ "x2 Speed is yours!", "good" },
			{ "+7,500 coins!", "good" },
			-- What is used at once is not the player's to keep.
			{ "Your Calm is full!", "good" },
			{ "Your cart is good as new!", "good" },
			{ "Nothing to use it on, so you got 400 coins!", "good" },
			{ "Second Chance saved for your next escape!", "good" },
			{ "Saved! Your beast is asleep again.", "good" },
			{ "Saved! First one's free.", "good" },
			{ "x8 Speed is waiting! Get the step before it.", "good" },
			{ "Your purchase is yours!", "good" },
		})
	end)
end)

describe("ShopPanel refusals", function()
	it("says why a purchase was refused", function()
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		ctx.PanelControls.close()
		local texts = {
			{ "coming_soon", "Coming soon!" },
			{ "busy", "Finish your other purchase first." },
			{ "needs_previous", "Get the step before it first." },
			{ "already_owned", "You already have it!" },
			{ "cart_fine", "Your cart is fine." },
			{ "calm_full", "Your Calm is already full." },
			{ "not_ready", "Still loading. Try again." },
			{ "server_error", "Something went wrong. Try again." },
			{ "rate_limited", "Slow down! Try again." },
			{ "in_progress", "Slow down! Try again." },
			{ "made_up", "Something went wrong. Try again." },
		}
		local expected = {}
		for _, pair in texts do
			ctx.ShopControls.Refused:Fire(pair[1])
			table.insert(expected, { pair[2], "bad" })
		end
		-- The window is gone, and its button with it: there is nothing to explain.
		ctx.ShopControls.Refused:Fire("no_window")

		expect(show.mock.calls).toEqual(expected)
	end)
end)
