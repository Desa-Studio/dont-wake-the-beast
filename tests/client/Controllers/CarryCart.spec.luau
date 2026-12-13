--!strict
-- Tests for Carry with a cart: the local player carries as many beasts as the slots of their cart
-- while it is out, and as their arms otherwise (decision D77).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Sends the local player's cargo and cart the way the server's state sync would.
local function send(cargo: { string }, mode: string)
	local listener = assert(harness.stateListener, "ClientState is not listening")
	local cage = { value = 100, at = 1000, rate = 0 }
	local cart = { index = 1, slots = 2, mode = mode, cage = cage, cageMax = 100 }
	listener({ values = { cargo = cargo, cart = cart }, cleared = {} })
end

describe("Carry with a cart", function()
	it("counts the free slots of the cart while it is out and the arms otherwise", function()
		expect(TripConfig.ArmSlots).toBe(1)

		send({ "beast-1" }, "out")
		expect(ctx.Carry.freeSlots()).toBe(1)

		send({ "beast-1" }, "parked")
		expect(ctx.Carry.freeSlots()).toBe(0)

		send({}, "broken")
		expect(ctx.Carry.freeSlots()).toBe(1)
	end)
end)
