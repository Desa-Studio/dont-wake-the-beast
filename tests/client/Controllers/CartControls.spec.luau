--!strict
-- Tests for CartControls: what the cart HUD reads and asks for (decision D77).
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

-- The first cart, out, its cage of 100 losing 8 per second from 1000 s of server time.
local CART = table.freeze({
	index = 1,
	slots = 2,
	mode = "out",
	cage = table.freeze({ value = 100, at = 1000, rate = 8 }),
	cageMax = 100,
	isResting = false,
})

-- How long the three requests stay locked after an answer: longer than a double tap takes.
local LOCK = 0.5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Set by a test whose fake server holds its answer; afterEach lets it go.
local released = true

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	released = true
end)

afterEach(function()
	released = true
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

local function sentCount(name: string): number
	local count = 0
	for _, sent in harness.sent do
		count += if sent.name == name then 1 else 0
	end
	return count
end

describe("CartControls state", function()
	it("reads the cart key and works the cage out on the shared clock", function()
		local seen: { string } = {}
		ctx.CartControls.Changed:Connect(function(view)
			table.insert(seen, if view then view.mode else "none")
		end)

		pushState({ cart = CART })
		local cage = ctx.CartControls.cageAt(1005)
		pushState({}, { "cart" })

		expect(cage).toBe(60)
		expect(seen).toEqual({ "out", "none" })
		expect(ctx.CartControls.view()).toBeNil()
		expect(ctx.CartControls.cageAt(1005)).toBeNil()
	end)

	it("ignores a cart that is not a CartView, a NaN cage included", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		pushState({ cart = CART })

		pushState({
			cart = { index = 1, slots = 2, mode = "flying", cage = CART.cage, cageMax = 100 },
		})
		pushState({
			cart = {
				index = 1,
				slots = 2,
				mode = "out",
				cage = { value = 0 / 0, at = 1000, rate = 8 },
				cageMax = 100,
			},
		})
		pushState({
			cart = {
				index = 1,
				slots = 2,
				mode = "broken",
				cage = CART.cage,
				cageMax = 100,
				repairAt = math.huge,
			},
		})
		pushState({ cart = 7 })

		expect(ctx.CartControls.view()).toEqual(CART)
		expect(#warn.mock.calls).toBe(4)
	end)
end)

describe("CartControls while its owner trains", function()
	it("knows a cart that waits for its owner to train from one that is parked", function()
		local resting = table.clone(CART) :: { [string]: unknown }
		resting.mode, resting.isResting = "parked", true
		pushState({ cart = resting })
		expect(ctx.CartControls.view()).toEqual(resting)

		resting.isResting = "yes"
		pushState({ cart = resting })
		expect(assert(ctx.CartControls.view()).isResting).toBe(false)
	end)
end)

describe("CartControls intents", function()
	it("sends CartTakeOut, CartPark and CartRepair", function()
		ctx.CartControls.takeOut()
		harness.clock:advance(LOCK)
		ctx.CartControls.park()
		harness.clock:advance(LOCK)
		ctx.CartControls.repair()

		expect(ClientHarness.sentNames(harness)).toEqual({ "CartTakeOut", "CartPark", "CartRepair" })
	end)

	it("tells a refusal with its code", function()
		harness.answers.CartTakeOut = function()
			return Result.fail("too_far")
		end
		local codes: { string } = {}
		ctx.CartControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)

		ctx.CartControls.takeOut()

		expect(codes).toEqual({ "too_far" })
	end)
end)

describe("CartControls lock", function()
	it("sends each request once while it waits and again after a refusal", function()
		released = false
		harness.answers.CartRepair = function()
			while not released do
				task.wait()
			end
			return Result.fail("no_coins")
		end

		ctx.CartControls.repair()
		ctx.CartControls.repair()
		local whileWaiting = sentCount("CartRepair")
		released = true
		task.wait()
		task.wait()
		harness.clock:advance(LOCK)
		ctx.CartControls.repair()

		expect(whileWaiting).toBe(1)
		expect(sentCount("CartRepair")).toBe(2)
	end)

	it(
		"sends nothing on the second tap of a double one, whatever the button offers by then",
		function()
			-- The answer is instant: the lock outlives it by LOCK.
			ctx.CartControls.takeOut()
			harness.clock:advance(LOCK - 0.1)
			ctx.CartControls.park()
			local afterTake = ClientHarness.sentNames(harness)
			harness.clock:advance(0.1)
			ctx.CartControls.park()

			expect(afterTake).toEqual({ "CartTakeOut" })
			expect(ClientHarness.sentNames(harness)).toEqual({ "CartTakeOut", "CartPark" })
		end
	)
end)

describe("CartControls without an answer", function()
	it("lets the player press again, and ignores the answer that comes late", function()
		released = false
		harness.answers.CartRepair = function()
			while not released do
				task.wait()
			end
			return Result.fail("no_coins")
		end
		local codes: { string } = {}
		ctx.CartControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)

		ctx.CartControls.repair()
		harness.clock:advance(10)
		ctx.CartControls.park()
		released = true
		task.wait()
		task.wait()

		expect(ClientHarness.sentNames(harness)).toEqual({ "CartRepair", "CartPark" })
		expect(codes).toEqual({})
	end)

	it("ignores the one that comes late when nothing else was asked too", function()
		released = false
		harness.answers.CartRepair = function()
			while not released do
				task.wait()
			end
			return Result.fail("no_coins")
		end
		local codes: { string } = {}
		ctx.CartControls.Refused:Connect(function(code: string)
			table.insert(codes, code)
		end)

		ctx.CartControls.repair()
		harness.clock:advance(9)
		released = true
		task.wait()
		task.wait()

		expect(codes).toEqual({})
		ctx.CartControls.park()
		expect(ClientHarness.sentNames(harness)).toEqual({ "CartRepair", "CartPark" })
	end)
end)

describe("CartControls while a request waits", function()
	it("asks for nothing else while a request waits for its answer", function()
		released = false
		harness.answers.CartRepair = function()
			while not released do
				task.wait()
			end
			return Result.ok(true)
		end

		ctx.CartControls.repair()
		harness.clock:advance(LOCK * 4)
		ctx.CartControls.park()

		expect(ClientHarness.sentNames(harness)).toEqual({ "CartRepair" })
	end)
end)
