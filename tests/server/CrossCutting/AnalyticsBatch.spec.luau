--!strict
-- Tests for the economy events of Analytics (decision D91): the plate pays twice per second, so
-- the collects of each player are added up and one event carries a minute of them; the other
-- changes of the balance go out one by one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Analytics)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.Economy)
local Context = require(ReplicatedStorage.Shared.Types.Context)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local RebirthSteps = require(ReplicatedStorage.Tests.server.Services.RebirthSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

type Session = Context.Session

local USER_ID = 7200
local PLAYERS = 8
-- How often the plate pays: a frame each lets every one of them pay.
local PLATE_SECONDS = EconomyConfig.CollectEverySeconds
local COLLECTS_PER_MINUTE = 120

local h: ServerHarness.Harness
-- What each player collected and how many times, as Pen says it.
local collected: { [number]: { coins: number, times: number } }

-- What an event of collects carries, and whose it is.
type Collect = { userId: number, amount: number, balance: number }

-- The events of collects the sink was sent, in order.
local function collects(): { Collect }
	local list: { Collect } = {}
	for _, entry in h.analytics.sent do
		local event = entry.event
		if event.kind == "economy" and event.sku == "Collect" then
			table.insert(
				list,
				{ userId = entry.userId, amount = event.amount, balance = event.balance }
			)
		end
	end
	return list
end

-- A player whose pen makes several coins between two payments of the plate stands on it.
local function onPlate(userId: number): (Player, Session)
	local fields = { beasts = PenSteps.beasts(6, "meadow_epic") }
	local player, session = PenSteps.seeded(h, userId, fields)
	PenSteps.toPlate(h, player)
	return player, session
end

-- Lets the plate pay `times` times.
local function pay(times: number)
	for _ = 1, times do
		ServerHarness.step(h, PLATE_SECONDS)
	end
end

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
	collected = {}
	h.ctx.Pen.Collected:Connect(function(session: Session, coins: number)
		local so = collected[session.userId] or { coins = 0, times = 0 }
		collected[session.userId] = { coins = so.coins + coins, times = so.times + 1 }
	end)
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("Analytics of the collects", function()
	it("adds a minute of collects into one event", function()
		local _, session = onPlate(USER_ID)
		pay(COLLECTS_PER_MINUTE)
		expect(collects()).toEqual({})
		local so = collected[USER_ID]
		expect(so.times).toBe(COLLECTS_PER_MINUTE)
		local balance = h.ctx.Wallet.balanceOf(session)

		-- A minute after the first collect, before the plate pays again.
		pay(1)
		expect(collects()).toEqual({ { userId = USER_ID, amount = so.coins, balance = balance } })

		pay(COLLECTS_PER_MINUTE)
		expect(#collects()).toBe(2)
	end)

	it("sends what is left when the player leaves", function()
		local player, session = onPlate(USER_ID)
		pay(3)
		local balance = h.ctx.Wallet.balanceOf(session)
		h.players:leave(player)

		local expected = { userId = USER_ID, amount = collected[USER_ID].coins, balance = balance }
		expect(collects()).toEqual({ expected })
		-- And nothing more of that player later.
		ServerHarness.step(h, Config.BatchSeconds * 2)
		expect(#collects()).toBe(1)
	end)
end)

describe("Analytics of the collects before an end", function()
	it("sends the collects before the rebirth that takes the coins", function()
		local player, session = PenSteps.seeded(h, USER_ID, RebirthSteps.e14(h))
		PenSteps.toPlate(h, player)
		pay(3)
		local balance = h.ctx.Wallet.balanceOf(session)
		assert(ServerHarness.act(h, session, "Rebirth", {}).ok, "expected a rebirth")

		local coins = {}
		for _, entry in h.analytics.sent do
			local event = entry.event
			if event.kind == "economy" then
				table.insert(coins, { event.sku, event.amount, event.balance } :: { unknown })
			end
		end
		expect(coins).toEqual({
			{ "Collect", collected[USER_ID].coins, balance },
			{ "Rebirth", balance, 0 },
		})
	end)

	it("sends what is left when the server closes, before anybody leaves", function()
		local _, session = onPlate(USER_ID)
		pay(3)
		-- What Persistence does as the store ends every profile: the engine may remove the player later,
		-- or never.
		h.ctx.PlayerSession.markEnded(session)
		pay(1)

		local balance = h.ctx.Wallet.balanceOf(session)
		local expected = { userId = USER_ID, amount = collected[USER_ID].coins, balance = balance }
		expect(collects()).toEqual({ expected })
	end)
end)

describe("Analytics of a busy server", function()
	it("sends a sale at once, apart from the collects", function()
		local _, session = onPlate(USER_ID)
		pay(1)
		local price = h.ctx.Pen.sell(session, 1, h.ctx.Pen.entriesOf(session)[1])
		assert(price.ok, "expected a sale")

		local entry = assert(h.analytics.sent[1], "expected an event")
		expect(#h.analytics.sent).toBe(1)
		expect(entry.event).toEqual({
			kind = "economy",
			flow = "Source",
			amount = price.value,
			balance = h.ctx.Wallet.balanceOf(session),
			transaction = "Gameplay",
			sku = "SellBeast",
		})
	end)

	it("stays under the limit on the plate", function()
		local players = {}
		for index = 1, PLAYERS do
			table.insert(players, (onPlate(USER_ID + index)))
		end
		pay(COLLECTS_PER_MINUTE)
		local times = 0
		for _, so in collected do
			times += so.times
		end
		expect(times).toBe(PLAYERS * COLLECTS_PER_MINUTE)

		for _, player in players do
			ServerHarness.moveTo(h, player, Vector3.new(0, 3, -200))
		end
		pay(2)
		expect(#collects()).toBe(PLAYERS)
		for _, event in collects() do
			expect(event.amount).toBe(collected[event.userId].coins)
		end
	end)
end)
