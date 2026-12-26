--!strict
-- Tests for how TripControls asks for a Calm: one at a time, never locked for good by an answer that does
-- not come, and quiet about the refusals the player can do nothing about.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local BAR =
	table.freeze({ id = "beast-1", species = "meadow_common", value = 50, at = 1000, rate = 2 })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- Why each Calm that did not start did not, as the player was told.
local codes: { string }
-- The answers of the server to CalmStart wait until this is true.
local released: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	codes = {}
	released = true
	ctx.TripControls.CalmRefused:Connect(function(code: string)
		table.insert(codes, code)
	end)
	ShopSteps.pushRaw(harness, { trip = { BAR }, calmCharges = 2 })
end)

afterEach(function()
	-- No answer is left waiting in a thread.
	released = true
	task.wait()
	ClientHarness.destroy(harness)
end)

local function press()
	ctx.Input.ActionBegan:Fire("Calm")
end

-- Lets the answers that waited arrive.
local function release()
	released = true
	task.wait()
	task.wait()
end

-- Whether the server of `serve` has a Calm in progress.
local calming = false

-- The server ended the Calm in progress, as it does when its player walks.
local function walkedAway()
	calming = false
end

-- The server takes one Calm at a time: it tells the state as it does, and answers once released.
local function serve()
	calming = false
	harness.answers.CalmStart = function()
		local result = if calming then Result.fail("busy") else Result.ok(true)
		calming = true
		while not released do
			task.wait()
		end
		return result
	end
end

describe("Calm requests", function()
	it("asks once for a double tap and says nothing", function()
		serve()
		released = false
		press()
		press()
		release()

		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart" })
		expect(codes).toEqual({})
	end)

	it("asks once for five presses in a second, though the Calm began at the first", function()
		serve()
		for number = 1, 5 do
			press()
			if number == 1 then
				ShopSteps.pushRaw(harness, { calm = { endsAt = harness.clock:now() + 2 } })
			end
			harness.clock:advance(0.2)
			task.wait()
		end

		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart" })
		expect(codes).toEqual({})
	end)
end)

describe("Calm requests after a Calm, with two beasts", function()
	it("takes a press at once while the other one is about to wake up", function()
		local low = table.clone(BAR) :: any
		low.id, low.value, low.at = "beast-2", 8, harness.clock:now() + 2
		local calmed = table.clone(BAR) :: any
		calmed.at = harness.clock:now() + 2
		ShopSteps.pushRaw(harness, { calm = { endsAt = harness.clock:now() + 2 } })
		harness.clock:advance(2.1)
		ShopSteps.pushRaw(harness, { trip = { calmed, low }, calmCharges = 1 }, { "calm" })
		press()
		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart" })
	end)
end)

describe("Calm requests after a Calm", function()
	it("takes no press for a second after one that ended well, and then a new one", function()
		ShopSteps.pushRaw(harness, { calm = { endsAt = harness.clock:now() + 2 } })
		harness.clock:advance(2.1)
		ShopSteps.pushRaw(harness, { calmCharges = 1 }, { "calm" })
		for _ = 1, 4 do
			press()
			harness.clock:advance(0.2)
		end
		expect(ClientHarness.sentNames(harness)).toEqual({})
		harness.clock:advance(0.3)
		press()
		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart" })
	end)

	it("begins again after one the player walked away from, before any answer", function()
		serve()
		released = false
		for round = 1, 3 do
			press()
			ShopSteps.pushRaw(harness, { calm = { endsAt = 1000 + round } })
			ShopSteps.pushRaw(harness, {}, { "calm" })
			walkedAway()
		end
		release()

		expect(ClientHarness.sentNames(harness)).toEqual({
			"CalmStart",
			"CalmStart",
			"CalmStart",
		})
		expect(codes).toEqual({})
	end)
end)

describe("Calm requests without an answer", function()
	it("can be pressed again when an answer never comes, and a late one says nothing", function()
		harness.answers.CalmStart = function()
			while not released do
				task.wait()
			end
			return Result.fail("nothing_to_calm")
		end
		released = false
		press()
		harness.clock:advance(7)
		press()
		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart" })

		harness.clock:advance(1)
		press()
		expect(ClientHarness.sentNames(harness)).toEqual({ "CalmStart", "CalmStart" })
		harness.clock:advance(8)
		release()
		expect(codes).toEqual({})
	end)
end)

describe("Calm refusals nobody is told", function()
	it("says nothing of a press too many nor of a server that loads", function()
		for _, code in { "busy", "rate_limited", "in_progress", "not_ready" } do
			harness.answers.CalmStart = function()
				return Result.fail(code)
			end
			press()
		end
		expect(#harness.sent).toBe(4)
		expect(codes).toEqual({})
	end)

	it("says nothing to a player without a living character", function()
		harness.answers.CalmStart = function()
			harness.ownPosition = nil
			return Result.fail("not_available")
		end
		press()
		ShopSteps.pushRaw(harness, { calmCharges = 0 })
		press()

		expect(codes).toEqual({})
	end)
end)
