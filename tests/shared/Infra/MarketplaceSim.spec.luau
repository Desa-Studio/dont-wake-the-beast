--!strict
-- Tests for MarketplaceSim: what has no id yet can be bought for pretend, with a receipt that goes
-- the way of a real one, and what has an id stays with the real marketplace (decision D93). Where it
-- may exist is in MarketplaceSimGuard.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local DevToolsConfig = require(ReplicatedStorage.Shared.Config.DevTools)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Timer = { at: number, fn: () -> () }
-- A receipt as the handler got it, and when.
type Got = { at: number, id: string, key: string? }

local PURCHASES = DevToolsConfig.Purchases
-- Reason: a test cannot create a real Player; the simulator reads only its UserId.
local PLAYER = ({ UserId = 7, Name = "Ada" } :: any) :: Player
local OTHER = ({ UserId = 8, Name = "Zoe" } :: any) :: Player

-- The shop of these tests: two products and a pass that exist in Roblox, and the rest without id,
-- whatever ids the game's own shop has. The simulator is required after this, or it would read the
-- game's own.
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	local products, passes =
		{}, {
			DoubleCoins = { TestId = 0, LiveId = 9000 },
			AutoCollect = { TestId = 909, LiveId = 9909 },
		}
	for _, key in Shop.ProductKeys do
		products[key] = { TestId = 0, LiveId = 9000 }
	end
	products.CoinsLarge = { TestId = 707, LiveId = 9707 }
	products.SpeedX16 = { TestId = 808, LiveId = 9808 }
	return { Products = products, Passes = passes }
end)
jest.mock(ReplicatedStorage.Shared.Rules.ShopIds, function()
	return FakeShop.testGame
end)

local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)

local live: FakeMarketplace.FakeMarketplace
local sim: MarketplaceSim.Sim
local now: number
local timers: { Timer }
local got: { Got }
local closed: { unknown }
-- Receipts and closes in the order they came.
local events: { string }
-- What the handler answers to each key; true for a key that is not here.
local answers: { [string]: boolean }

local function delay(seconds: number, fn: () -> ())
	table.insert(timers, { at = now + seconds, fn = fn })
end

-- Lets `seconds` pass, running each timer at its instant.
local function pass(seconds: number)
	local target = now + seconds
	while true do
		table.sort(timers, function(a: Timer, b: Timer): boolean
			return a.at < b.at
		end)
		local nextTimer = timers[1]
		if nextTimer == nil or nextTimer.at > target then
			break
		end
		table.remove(timers, 1)
		now = nextTimer.at
		-- In a thread of its own, as task.delay runs it.
		task.spawn(nextTimer.fn)
	end
	now = target
end

-- Changes the mode until it is `mode`.
local function choose(mode: MarketplaceSim.Mode)
	while sim.mode() ~= mode do
		sim.nextMode()
	end
end

-- Buys `key` and lets its prompt close.
local function buy(key: string)
	sim.prompt(PLAYER, key)
	pass(PURCHASES.CloseSeconds)
end

local function keysGot(): { string }
	local keys = {}
	for _, receipt in got do
		table.insert(keys, receipt.key or "none")
	end
	return keys
end

local function handle(receipt: Shop.Receipt): boolean
	table.insert(got, { at = now, id = receipt.purchaseId, key = receipt.key })
	table.insert(events, `receipt {receipt.key}`)
	return receipt.key == nil or answers[receipt.key] ~= false
end

beforeEach(function()
	now, timers, got, closed, events, answers = 0, {}, {}, {}, {}, {}
	live = FakeMarketplace.new()
	live:sell("CoinsLarge", "SpeedX16", "AutoCollect")
	sim = MarketplaceSim.new(live:asMarketplace(), delay)
	sim.onReceipt(handle)
	sim.PromptClosed:Connect(function(player: Player, key: string, bought: boolean)
		table.insert(closed, { player.UserId, key, bought } :: { unknown })
		table.insert(events, `closed {key}`)
	end)
end)

describe("MarketplaceSim beside the real marketplace", function()
	it("sells every key with an empty id", function()
		for _, key in { "SpeedX2", "CoinsSmall", "SecondChance", "DoubleCoins" } do
			expect(sim.isForSale(key)).toBe(true)
			sim.prompt(PLAYER, key)
		end
		expect(live.prompts).toEqual({})
	end)

	it("does not sell a key the shop does not have", function()
		expect(sim.isForSale("Nothing")).toBe(false)
	end)

	it("leaves a key with an id to the real marketplace", function()
		for _, mode in MarketplaceSim.MODES do
			choose(mode)
			sim.prompt(PLAYER, "CoinsLarge")
			sim.prompt(PLAYER, "AutoCollect")
		end
		pass(100)

		expect(#live.prompts).toBe(2 * #MarketplaceSim.MODES)
		expect(closed).toEqual({})
		expect(got).toEqual({})
		expect(sim.isForSale("CoinsLarge")).toBe(true)
		expect(sim.ownsPass(PLAYER, "AutoCollect")).toBe(false)
		live:own(PLAYER.UserId, "AutoCollect", true)
		expect(sim.ownsPass(PLAYER, "AutoCollect")).toBe(true)
	end)

	it("does not sell a key with an id that the real marketplace does not sell", function()
		live = FakeMarketplace.new()
		sim = MarketplaceSim.new(live:asMarketplace(), delay)
		expect(sim.isForSale("CoinsLarge")).toBe(false)
	end)

	it("hands the receipt handler to the real marketplace", function()
		local decision = live:receipt(PLAYER.UserId, "CoinsLarge", "real-1")
		expect(decision).toEqual({ done = true, granted = true })
		expect(got).toEqual({ { at = 0, id = "real-1", key = "CoinsLarge" } })
	end)

	it("passes on a real prompt that closed", function()
		live:closePrompt(PLAYER, "CoinsLarge", true)
		expect(closed).toEqual({ { 7, "CoinsLarge", true } :: { unknown } })
	end)
end)

describe("MarketplaceSim modes", function()
	it("goes round the five modes, from Buy", function()
		local modes: { string } = { sim.mode() }
		for _ = 1, 5 do
			table.insert(modes, sim.nextMode())
		end
		expect(modes).toEqual({ "Buy", "Cancel", "Late", "Twice", "Ahead", "Buy" })
	end)

	it("sends one receipt on Buy", function()
		buy("CoinsSmall")
		pass(100)

		expect(closed).toEqual({ { 7, "CoinsSmall", true } :: { unknown } })
		expect(#got).toBe(1)
		expect(got[1].at).toBe(PURCHASES.PaySeconds)
		expect(got[1].key).toBe("CoinsSmall")
		expect(got[1].id).toMatch("^sim%-%x+%-")
	end)

	it("sends none on Cancel", function()
		choose("Cancel")
		buy("CoinsSmall")
		pass(100)
		expect(closed).toEqual({ { 7, "CoinsSmall", false } :: { unknown } })
		expect(got).toEqual({})
	end)
end)

-- Roblox sends the receipt once the purchase is done and says that the prompt closed when the player
-- presses OK: the receipt may have ended by then.
describe("MarketplaceSim order of the receipt and the close", function()
	it("has the receipt processed before the prompt closes on Buy", function()
		sim.prompt(PLAYER, "CoinsSmall")
		pass(PURCHASES.CloseSeconds - 0.1)
		expect(events).toEqual({ "receipt CoinsSmall" })
		pass(0.1)
		expect(events).toEqual({ "receipt CoinsSmall", "closed CoinsSmall" })
	end)

	it("closes the prompt before the receipt on Late", function()
		choose("Late")
		buy("CoinsSmall")
		expect(events).toEqual({ "closed CoinsSmall" })
		pass(100)
		expect(events).toEqual({ "closed CoinsSmall", "receipt CoinsSmall" })
	end)

	it("closes the prompt after both copies on Twice", function()
		choose("Twice")
		buy("CoinsSmall")
		expect(events).toEqual({ "receipt CoinsSmall", "receipt CoinsSmall", "closed CoinsSmall" })
	end)

	it("closes the prompt between the two steps on Ahead", function()
		choose("Ahead")
		buy("SpeedX2")
		pass(100)
		expect(events).toEqual({ "receipt SpeedX4", "closed SpeedX2", "receipt SpeedX2" })
	end)
end)

describe("MarketplaceSim receipts by mode", function()
	it("starts the second copy while the first one waits on Twice", function()
		local started: { thread } = {}
		sim.onReceipt(function(): boolean
			table.insert(started, coroutine.running())
			return coroutine.yield()
		end)
		choose("Twice")
		buy("CoinsSmall")
		expect(#started).toBe(2)

		for _, copy in started do
			task.spawn(copy, true)
		end
		buy("CoinsMedium")
		-- Four and no more: neither copy came back as refused.
		expect(#started).toBe(4)
	end)

	it("sends it after 40 s on Late", function()
		choose("Late")
		buy("SecondChance")
		expect(closed).toEqual({ { 7, "SecondChance", true } :: { unknown } })
		pass(39.9)
		expect(got).toEqual({})
		pass(0.1)
		expect(keysGot()).toEqual({ "SecondChance" })
	end)

	it("sends the same id twice on Twice", function()
		choose("Twice")
		buy("CoinsSmall")
		pass(100)
		expect(keysGot()).toEqual({ "CoinsSmall", "CoinsSmall" })
		expect(got[1].id).toBe(got[2].id)
	end)

	it("keeps the mode a purchase started with", function()
		sim.prompt(PLAYER, "CoinsSmall")
		choose("Cancel")
		pass(100)
		expect(keysGot()).toEqual({ "CoinsSmall" })
	end)
end)

describe("MarketplaceSim on Ahead", function()
	beforeEach(function()
		choose("Ahead")
	end)

	it("sends the next step first on Ahead", function()
		buy("SpeedX2")
		expect(closed).toEqual({ { 7, "SpeedX2", true } :: { unknown } })
		expect(keysGot()).toEqual({ "SpeedX4" })
		pass(100)
		expect(keysGot()).toEqual({ "SpeedX4", "SpeedX2" })
		expect(got[2].at - got[1].at).toBe(5)
		expect(got[1].id).never.toBe(got[2].id)
	end)

	it("goes up to the last step, which has none after it", function()
		buy("SpeedX128")
		pass(100)
		buy("SpeedX256")
		pass(100)
		expect(keysGot()).toEqual({ "SpeedX256", "SpeedX128", "SpeedX256" })
	end)

	it("never makes up a receipt of a step that has an id", function()
		buy("SpeedX8")
		pass(100)
		expect(keysGot()).toEqual({ "SpeedX8" })
	end)

	it("is Buy for what is no step", function()
		buy("CoinsSmall")
		expect(keysGot()).toEqual({ "CoinsSmall" })
		pass(100)
		expect(#got).toBe(1)
	end)
end)

describe("MarketplaceSim refused receipts", function()
	it("sends a refused receipt again with the next purchase", function()
		answers.SpeedX4 = false
		buy("SpeedX4")
		pass(1000)
		expect(keysGot()).toEqual({ "SpeedX4" })

		answers.SpeedX4 = true
		buy("SpeedX2")
		expect(keysGot()).toEqual({ "SpeedX4", "SpeedX2", "SpeedX4" })
		expect(got[3].id).toBe(got[1].id)

		buy("CoinsSmall")
		expect(#got).toBe(4)
	end)

	it("does not send it with a purchase that was cancelled or of another player", function()
		answers.SpeedX4 = false
		buy("SpeedX4")
		sim.prompt(OTHER, "CoinsSmall")
		pass(PURCHASES.CloseSeconds)
		choose("Cancel")
		buy("CoinsSmall")
		expect(keysGot()).toEqual({ "SpeedX4", "CoinsSmall" })
	end)

	it("sends once a receipt refused twice", function()
		answers.SpeedX4 = false
		choose("Twice")
		buy("SpeedX4")
		choose("Buy")
		buy("CoinsSmall")
		expect(keysGot()).toEqual({ "SpeedX4", "SpeedX4", "CoinsSmall", "SpeedX4" })
	end)

	it("takes a handler that throws for a refusal", function()
		local fails = true
		sim.onReceipt(function(receipt: Shop.Receipt): boolean
			if fails then
				error("grant broke")
			end
			return handle(receipt)
		end)
		buy("SpeedX4")
		fails = false
		buy("CoinsSmall")
		expect(keysGot()).toEqual({ "CoinsSmall", "SpeedX4" })
	end)
end)

describe("MarketplaceSim passes", function()
	it("owns a pass after buying it", function()
		expect(sim.ownsPass(PLAYER, "DoubleCoins")).toBe(false)
		local ownedAtClose: boolean? = nil
		sim.PromptClosed:Connect(function(player: Player)
			ownedAtClose = sim.ownsPass(player, "DoubleCoins")
		end)
		buy("DoubleCoins")
		pass(100)

		expect(ownedAtClose).toBe(true)
		expect(sim.ownsPass(PLAYER, "DoubleCoins")).toBe(true)
		expect(sim.ownsPass(OTHER, "DoubleCoins")).toBe(false)
		expect(closed).toEqual({ { 7, "DoubleCoins", true } :: { unknown } })
		expect(got).toEqual({})
	end)

	it("does not own a pass whose prompt was cancelled", function()
		choose("Cancel")
		buy("DoubleCoins")
		expect(sim.ownsPass(PLAYER, "DoubleCoins")).toBe(false)
	end)
end)
