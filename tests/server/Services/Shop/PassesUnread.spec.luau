--!strict
-- Tests for Shop, the passes Roblox has not told about yet: the client hears which they are, so that
-- the shop does not offer them to someone who may own them (decision D87).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local FakeMarketplace = require(ReplicatedStorage.Tests.fakes.FakeMarketplace)
local FakeShop = require(ReplicatedStorage.Tests.fakes.FakeShop)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local ShopSteps = require(script.Parent.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Nothing has an id, whatever ids the game's own shop has. The simulator is required after this.
jest.mock(ReplicatedStorage.Shared.Config.Shop, function()
	return FakeShop.configWith({})
end)

local MarketplaceSim = require(ReplicatedStorage.Shared.Infra.MarketplaceSim)

local A = 8000000001
local GATE = Vector3.new(0, 3, 0)
local NOT_READY = { ok = false, code = "not_ready" }

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	local Log = require(ReplicatedStorage.Shared.Infra.Log)
	jest.spyOn(Log, "warn").mockImplementation(function() end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

-- The shop the client of `player` was last told.
local function shopOf(player: Player): any
	ServerHarness.step(h, 0.2)
	return ServerHarness.lastState(h, player, "shop")
end

describe("The passes that were not read yet", function()
	it("are told to the client until each one is read", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:own(A, "DoubleCoins", true)
		h.marketplace:holdOwns()
		local player = ServerHarness.enter(h, A, GATE)
		expect(shopOf(player).unread).toEqual({ "DoubleCoins", "AutoCollect" })

		-- Not owned: nothing changed for the player but that it is known.
		h.marketplace:releaseOwns("AutoCollect")
		expect(shopOf(player).unread).toEqual({ "DoubleCoins" })
		expect(shopOf(player).passes).toEqual({})

		h.marketplace:releaseOwns()
		expect(shopOf(player).unread).toBeNil()
		expect(shopOf(player).passes).toEqual({ "DoubleCoins" })
	end)

	it("stay so while Roblox does not answer, and only the first time", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:failOwns(1)
		local player = ServerHarness.enter(h, A, GATE)
		expect(shopOf(player).unread).toEqual({ "DoubleCoins" })

		ServerHarness.step(h, 10)
		expect(shopOf(player).unread).toBeNil()

		h.marketplace:failOwns(1)
		ServerHarness.step(h, 60)
		expect(shopOf(player).unread).toBeNil()
	end)

	it("are none when no pass is for sale", function()
		local player = ServerHarness.enter(h, A, GATE)

		expect(shopOf(player).unread).toBeNil()
	end)
end)

describe("BuyPass of a pass that was not read yet", function()
	it("answers not_ready and opens no prompt until Roblox tells", function()
		h.marketplace:sell("DoubleCoins", "AutoCollect")
		h.marketplace:holdOwns()
		h.marketplace:releaseOwns("AutoCollect")
		local _, session = ServerHarness.enter(h, A, GATE)

		expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual(NOT_READY)
		expect(h.marketplace.prompts).toEqual({})
		-- The other one is known: it does not wait for this one.
		expect(ShopSteps.buyPass(h, session, "AutoCollect").ok).toBe(true)
		h.marketplace:closePrompt(session.player, "AutoCollect", false)

		h.marketplace:releaseOwns()
		expect(ShopSteps.buyPass(h, session, "DoubleCoins").ok).toBe(true)
		expect(h.marketplace.prompts).toEqual({
			{ userId = A, key = "AutoCollect" },
			{ userId = A, key = "DoubleCoins" },
		})
	end)

	it("answers not_ready while its reads fail", function()
		h.marketplace:sell("DoubleCoins")
		h.marketplace:failOwns(1)
		local _, session = ServerHarness.enter(h, A, GATE)

		expect(ShopSteps.buyPass(h, session, "DoubleCoins")).toEqual(NOT_READY)

		ServerHarness.step(h, 10)
		expect(ShopSteps.buyPass(h, session, "DoubleCoins").ok).toBe(true)
	end)
end)

describe("BuyPass in a trial server", function()
	it("opens the trial prompt of a pass without an id", function()
		ServerHarness.destroy(h)
		jest.resetModules()
		-- What the trial purchases do later: the first thing is to close the prompt.
		local later: { () -> () } = {}
		local live = FakeMarketplace.new():asMarketplace()
		h = ServerHarness.boot({
			marketplace = MarketplaceSim.new(live, function(_, act)
				table.insert(later, act)
			end),
		})
		local _, session = ServerHarness.enter(h, A, GATE)

		expect(ShopSteps.buyPass(h, session, "DoubleCoins").ok).toBe(true)

		expect(#later).toBe(1)
		later[1]()
		expect(h.ctx.Shop.hasPass(session, "DoubleCoins")).toBe(true)
	end)
end)
