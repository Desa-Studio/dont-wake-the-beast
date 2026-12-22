--!strict
-- Tests for Shop, receipts against time: a profile still loading, a player who is not here or
-- leaves, and a save that is late or fails (decision D86). A receipt is confirmed only when the
-- store kept it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local PenSteps = require(ReplicatedStorage.Tests.server.Services.Pen.PenSteps)
local ShopSteps = require(script.Parent.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A = 8000000001
local BAG = 1000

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

describe("A receipt before the profile", function()
	it("waits for a profile that is loading", function()
		local player = h.players:join(A)
		local decision = h.marketplace:receipt(A, "CoinsSmall", "r1")
		ShopSteps.pass(h, 30)
		expect(decision.done).toBe(false)

		h.store:answer()
		ShopSteps.pass(h, 0)

		expect(decision.granted).toBe(true)
		local session = assert(h.ctx.PlayerSession.get(player), "expected a session")
		expect(ShopSteps.profileOf(session).coins).toBe(BAG)
	end)

	it("answers no when the load fails", function()
		h.players:join(A)
		h.store:failNext(3)
		local decision = h.marketplace:receipt(A, "CoinsSmall", "r1")

		for _ = 1, 4 do
			h.store:answer()
			ShopSteps.pass(h, 5)
		end

		expect({ decision.done, decision.granted }).toEqual({ true, false })
		expect(h.store:saved(PenSteps.keyOf(A))).toBeNil()
	end)
end)

describe("A receipt without a session", function()
	it("answers no for a player who is not here", function()
		local decision = h.marketplace:receipt(A, "CoinsSmall", "r1")

		expect({ decision.done, decision.granted }).toEqual({ true, false })
	end)

	it("answers no for a player here whose session never opens", function()
		-- Reason: a player the server lists before anyone heard of them.
		local players = h.players :: any
		players.GetPlayers = function()
			return { { UserId = A } }
		end

		local decision = h.marketplace:receipt(A, "CoinsSmall", "r1")
		ShopSteps.pass(h, 9)
		expect(decision.done).toBe(false)
		ShopSteps.pass(h, 1)

		expect({ decision.done, decision.granted }).toEqual({ true, false })
	end)

	it("grants to a player whose session opens a moment later", function()
		-- Reason: as above.
		local players = h.players :: any
		players.GetPlayers = function()
			return { { UserId = A } }
		end
		local decision = h.marketplace:receipt(A, "CoinsSmall", "r1")
		ShopSteps.pass(h, 5)

		ServerHarness.enter(h, A, CartSteps.MEADOW)
		ShopSteps.pass(h, 0)

		expect(decision.granted).toBe(true)
		expect(PenSteps.saved(h, A).coins).toBe(BAG)
	end)

	it("answers no once another server took the profile", function()
		local _, session = PenSteps.seeded(h, A, {})
		h.ctx.PlayerSession.markEnded(session)

		expect(ShopSteps.receipt(h, session, "CoinsSmall", "r1").granted).toBe(false)
		expect(ShopSteps.profileOf(session).coins).toBe(0)
	end)
end)

describe("A player who leaves", function()
	it("grants when the player leaves during the save", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.store:holdSaves()
		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		ShopSteps.pass(h, 1)
		h.players:leave(player)
		ShopSteps.pass(h, 1)
		-- The session ended, and nothing is saved yet.
		expect(decision.done).toBe(false)

		h.store:finishSaves()
		ShopSteps.pass(h, 0)

		expect(decision.granted).toBe(true)
		expect(PenSteps.saved(h, A).purchaseIds).toEqual({ "r1" })
		expect(PenSteps.saved(h, A).coins).toBe(BAG)
	end)

	it("confirms at the next visit when the last save landed too late", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.store:holdSaves()
		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		h.players:leave(player)
		ShopSteps.giveUpSaving(h)
		expect({ decision.done, decision.granted }).toEqual({ true, false })
		h.store:finishSaves()

		local _, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		expect(ShopSteps.receipt(h, again, "CoinsSmall", "r1").granted).toBe(true)

		expect(ShopSteps.profileOf(again).coins).toBe(BAG)
	end)
end)

describe("A receipt sent again at the next visit", function()
	it("grants in the next session what the last one could not save", function()
		local _, session = PenSteps.seeded(h, A, {})
		h.store:holdSaves()
		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		-- Another server took the profile: nothing of this session is saved.
		h.store:loseSession(PenSteps.keyOf(A))
		ShopSteps.giveUpSaving(h)
		expect({ decision.done, decision.granted }).toEqual({ true, false })
		h.store:finishSaves()

		local _, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		expect(ShopSteps.profileOf(again).coins).toBe(0)
		expect(ShopSteps.receipt(h, again, "CoinsSmall", "r1").granted).toBe(true)

		expect(ShopSteps.profileOf(again).coins).toBe(BAG)
	end)
end)

describe("A save that does not land", function()
	it("does not confirm a save that failed", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.store:failSaves(3)

		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		ShopSteps.giveUpSaving(h)
		expect({ decision.done, decision.granted }).toEqual({ true, false })

		expect(ShopSteps.receipt(h, session, "CoinsSmall", "r1").granted).toBe(true)
		expect(ShopSteps.profileOf(session).coins).toBe(BAG)
		expect(#ShopSteps.notices(h, player)).toBe(1)
	end)

	it("confirms without granting again a receipt whose save landed too late", function()
		local player, session = PenSteps.seeded(h, A, {})
		h.store:holdSaves()
		local decision = ShopSteps.receipt(h, session, "CoinsSmall", "r1")
		ShopSteps.giveUpSaving(h)
		expect({ decision.done, decision.granted }).toEqual({ true, false })
		h.store:finishSaves()
		h.players:leave(player)

		-- Roblox sends it again as the player comes back: the profile already has it.
		local _, again = ServerHarness.enter(h, A, CartSteps.MEADOW)
		expect(ShopSteps.receipt(h, again, "CoinsSmall", "r1").granted).toBe(true)

		expect(ShopSteps.profileOf(again).coins).toBe(BAG)
		expect(ShopSteps.profileOf(again).purchaseIds).toEqual({ "r1" })
	end)
end)
