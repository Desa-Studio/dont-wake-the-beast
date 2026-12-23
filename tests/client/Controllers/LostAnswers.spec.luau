--!strict
-- Tests for the shop and the collection when an answer is late or never comes: the player can press
-- again, what they paid for still arrives, and a reward is told once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than a request waits.
local TOO_LONG = 8.1

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Gives the answer of each request the server holds, from the first one.
local held: { (result: unknown) -> () }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	held = {}
	for _, action in { "ClaimCollectionReward", "BuyProduct", "BuyPass", "SecondChanceRequest" } do
		harness.answers[action] = function(): unknown
			local waiting = coroutine.running()
			table.insert(held, function(result: unknown)
				task.spawn(waiting, result)
			end)
			return coroutine.yield()
		end
	end
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

-- The biomes whose reward the player is told about.
local function followPaid(): { string }
	local paid = {}
	ctx.CollectionControls.Claimed:Connect(function(biome: string, coins: number)
		table.insert(paid, `{biome} {coins}`)
	end)
	return paid
end

describe("CollectionControls without an answer", function()
	it("lets the player claim again after 8 s, as the same request", function()
		local controls = ctx.CollectionControls
		local paid = followPaid()

		controls.claim("Meadow")
		ClientHarness.advance(harness, 7.9)
		expect(controls.claiming()).toBe("Meadow")
		ClientHarness.advance(harness, 0.2)
		expect(controls.claiming()).toBeNil()
		controls.claim("Meadow")

		-- The server does each opId once.
		expect(#harness.sent).toBe(2)
		expect(harness.sent[2].opId).toBe(harness.sent[1].opId)

		-- Both answers come in the end: it is one reward.
		held[2](Result.ok(5000))
		held[1](Result.ok(5000))
		push({ collection = { obtained = {}, claimed = { Meadow = true } } })
		expect(paid).toEqual({ "Meadow 5000" })
		expect(controls.claiming()).toBeNil()
	end)

	it("tells of a reward paid late, and not of a refusal", function()
		local controls = ctx.CollectionControls
		local paid, codes = followPaid(), {}
		controls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)

		controls.claim("Meadow")
		controls.claim("Swamp")
		expect(#harness.sent).toBe(1)
		ClientHarness.advance(harness, TOO_LONG)
		controls.claim("Swamp")
		ClientHarness.advance(harness, TOO_LONG)
		held[1](Result.ok(5000))
		held[2](Result.fail("incomplete"))

		expect(paid).toEqual({ "Meadow 5000" })
		expect(codes).toEqual({})
	end)
end)

describe("CollectionControls when a repeat is refused", function()
	-- Claims Meadow twice, the first time without an answer, and has the second refused.
	local function claimAgain(): ({ string }, { string })
		local paid, codes = followPaid(), {}
		ctx.CollectionControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		ctx.CollectionControls.claim("Meadow")
		ClientHarness.advance(harness, TOO_LONG)
		ctx.CollectionControls.claim("Meadow")
		held[2](Result.fail("incomplete"))
		return paid, codes
	end

	it("asks once more and hears only the good answer", function()
		local paid, codes = claimAgain()

		expect(#harness.sent).toBe(3)
		expect(harness.sent[3].opId == harness.sent[1].opId).toBe(false)
		expect(ctx.CollectionControls.claiming()).toBe("Meadow")
		expect(codes).toEqual({})

		held[3](Result.ok(5000))
		push({ collection = { obtained = {}, claimed = { Meadow = true } } })
		expect(paid).toEqual({ "Meadow 5000" })
		expect(codes).toEqual({})
		expect(ctx.CollectionControls.claiming()).toBeNil()
	end)

	it("hears a second refusal once", function()
		local paid, codes = claimAgain()

		assert(held[3], "expected a third request")(Result.fail("incomplete"))

		expect(#harness.sent).toBe(3)
		expect(paid).toEqual({})
		expect(codes).toEqual({ "incomplete" })
	end)
end)

describe("ShopControls without an answer", function()
	it("lets the player press again after 8 s, as a new request", function()
		local controls = ctx.ShopControls
		local heard = {}
		controls.AskingChanged:Connect(function(key: string)
			table.insert(heard, `{key} {controls.isAsking(key)}`)
		end)

		controls.buy("CoinsSmall")
		ClientHarness.advance(harness, 4)
		controls.buy("DoubleCoins")
		ClientHarness.advance(harness, 4.1)
		expect(heard).toEqual({ "CoinsSmall true", "DoubleCoins true", "CoinsSmall false" })
		controls.buy("CoinsSmall")

		-- Another prompt, not the first one again: Roblox asks the player each time.
		expect(#harness.sent).toBe(3)
		expect(harness.sent[3].opId == harness.sent[1].opId).toBe(false)
	end)

	it("says nothing of a late answer, and tells of a purchase that comes later", function()
		local codes, notices = {}, {}
		ctx.ShopControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)
		ctx.NetClient.PurchaseNoticed:Connect(function(notice)
			table.insert(notices, notice.key)
		end)

		ctx.ShopControls.buy("CoinsSmall")
		ClientHarness.advance(harness, TOO_LONG)
		held[1](Result.fail("busy"))
		ClientHarness.notice(
			harness,
			{ kind = "purchase", key = "CoinsSmall", outcome = "granted", coins = 1000 }
		)

		expect(codes).toEqual({})
		expect(notices).toEqual({ "CoinsSmall" })
		expect(ctx.ShopControls.isAsking("CoinsSmall")).toBe(false)
	end)
end)
