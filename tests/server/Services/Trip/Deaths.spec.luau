--!strict
-- Tests for Trip, a character that is replaced without dying: what it carried is dropped where it
-- was, as in a death, and does not come home with the new one (R001-T121).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ServerHarness = require(ReplicatedStorage.Tests.server.ServerHarness)
local CartSteps = require(ReplicatedStorage.Tests.server.Services.Carts.CartSteps)
local EscapeSteps = require(ReplicatedStorage.Tests.server.Services.Trip.EscapeSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local A, B = 8000000001, 8000000002
-- As near as an awake beast lands to whoever lost it.
local NEAR = TripConfig.LooseDropStuds + 1

local h: ServerHarness.Harness

beforeEach(function()
	jest.resetModules()
	h = ServerHarness.boot()
end)

afterEach(function()
	ServerHarness.destroy(h)
end)

describe("A character that left without dying", function()
	it("drops the cargo of a character that left without dying", function()
		local player, session = CartSteps.enter(h, A, { rebirths = 0 })
		local beastId = CartSteps.capture(h, session)
		EscapeSteps.settle(h)
		local ended = {}
		h.ctx.Trip.TripEnded:Connect(function(_, reason)
			table.insert(ended, reason)
		end)

		local delivery = CartSteps.plotOf(h, session).delivery.center
		h.players:spawn(player, Vector3.new(delivery.x, 3, delivery.z))
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.distance(h, beastId, CartSteps.spotOf(A)) < NEAR).toBe(true)
		expect(h.ctx.Trip.countOf(session)).toBe(0)
		expect(h.ctx.Pen.entriesOf(session)).toEqual({})
		expect(ended).toEqual({ "lost" })
	end)

	it("empties the cart too, which stays whole", function()
		local player, session = CartSteps.enter(h, A)
		CartSteps.capture(h, session)
		CartSteps.capture(h, session)
		EscapeSteps.settle(h)

		h.players:spawn(player)
		EscapeSteps.settle(h)

		expect(h.ctx.Trip.countOf(session)).toBe(0)
		expect(CartSteps.view(h, session).mode).toBe("out")
		expect(h.ctx.Trip.loadOf(session).weight).toBe(0)
	end)

	it("ends the Calm it was giving without spending the charge", function()
		local _, a = CartSteps.enter(h, A, { rebirths = 0 })
		CartSteps.capture(h, a)
		ServerHarness.run(h, 10)
		local helper, b = CartSteps.enter(h, B, { rebirths = 0 })
		CartSteps.teleport(h, b, CartSteps.spotOf(A) + Vector3.new(4, 0, 0))
		assert(ServerHarness.act(h, b, "CalmStart", { targetUserId = A }).ok, "expected a Calm")

		h.players:spawn(helper, CartSteps.spotOf(A) + Vector3.new(4, 0, 0))
		ServerHarness.run(h, TripConfig.CalmSeconds + 1)

		expect(h.ctx.Trip.calmChargesOf(b)).toBe(TripConfig.CalmCharges)
		expect(CartSteps.bar(h, a, 1) < TripConfig.SleepMax - 10).toBe(true)
	end)
end)

describe("A character announced or replaced at a bad moment", function()
	it("closes the escape window and lets its beast go where it opened", function()
		h.marketplace:sell("SecondChance")
		local player, session = CartSteps.enter(h, A, { rebirths = 0 })
		local beastId = EscapeSteps.open(h, player, session)
		local ended = {}
		h.ctx.Trip.TripEnded:Connect(function(_, reason)
			table.insert(ended, reason)
		end)

		h.players:spawn(player)
		EscapeSteps.settle(h)

		expect(EscapeSteps.view(h, player)).toBeNil()
		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
		expect(EscapeSteps.distance(h, beastId, CartSteps.spotOf(A)) < NEAR).toBe(true)
		expect({ h.ctx.Trip.countOf(session), ended }).toEqual({ 0, { "lost" } } :: { any })
	end)

	it("keeps the cargo when the same character is announced twice", function()
		local player, session = CartSteps.enter(h, A, { rebirths = 0 })
		local beastId = CartSteps.capture(h, session)

		-- Reason: the fake player is a table with a signal that a test may fire.
		local fake = player :: any
		fake.CharacterAdded:Fire(fake.Character)
		EscapeSteps.settle(h)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Carried")
		expect(h.ctx.Trip.countOf(session)).toBe(1)
	end)

	it("hears the death of the new one though dropping what the last carried threw", function()
		local player, session = CartSteps.enter(h, A, { rebirths = 0 })
		local broken = jest.spyOn(h.ctx.Carts, "setCageDamage").mockImplementation(function()
			error("a drop that breaks")
		end)
		h.players:spawn(player)
		broken.mockRestore()
		local beastId = CartSteps.capture(h, session)

		ServerHarness.die(h, player)

		expect(EscapeSteps.stateOf(h, beastId)).toBe("Loose")
	end)
end)
