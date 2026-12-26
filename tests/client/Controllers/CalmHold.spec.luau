--!strict
-- Tests for TripControls while the button of Calm is held: it goes on asking until a Calm ends well, as who is
-- scared presses before they stop, or moves a little in the middle of one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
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
local codes: { string }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	codes = {}
	ctx.TripControls.CalmRefused:Connect(function(code: string)
		table.insert(codes, code)
	end)
	harness.answers.CalmStart = function()
		return Result.ok(true)
	end
	ShopSteps.pushRaw(harness, { trip = { BAR }, calmCharges = 2 })
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function hold()
	ctx.Input.ActionBegan:Fire("Calm")
end

local function letGo()
	ctx.Input.ActionEnded:Fire("Calm")
end

-- Lets `seconds` go by, a tenth at a time, and returns how many times it was asked for meanwhile.
local function asksIn(seconds: number): number
	local before = #harness.sent
	for _ = 1, math.round(seconds * 10) do
		ClientHarness.advance(harness, 0.1)
		task.wait()
	end
	return #harness.sent - before
end

-- The server began a Calm, or took it away.
local function began()
	local calm = { endsAt = harness.clock:now() + TripConfig.CalmSeconds }
	ShopSteps.pushRaw(harness, { calm = calm })
end

local function ended()
	ShopSteps.pushRaw(harness, {}, { "calm" })
end

-- The Calm did what it was for, and took a charge.
local function paid()
	ShopSteps.pushRaw(harness, { calmCharges = 1 }, { "calm" })
end

describe("Calm with the button held", function()
	it("asks again before the server forgets it, and no more once it begins", function()
		hold()
		local asks = asksIn(2.5)
		expect(asks >= math.floor(2.5 / TripConfig.CalmWaitSeconds) and asks <= 5).toBe(true)
		began()
		expect(asksIn(TripConfig.CalmSeconds - 0.1)).toBe(0)
	end)

	it("does not begin another after one that ended well, however long it is held", function()
		hold()
		began()
		asksIn(TripConfig.CalmSeconds + 0.1)
		paid()
		expect(asksIn(3)).toBe(0)
		letGo()
		hold()
		expect(#harness.sent).toBe(2)
	end)

	it("asks again when a step cut it", function()
		hold()
		began()
		asksIn(0.8)
		ended()
		expect(asksIn(0.3)).toBe(1)
	end)

	it("asks again when it was cut at the very end, though the news comes late", function()
		hold()
		began()
		asksIn(TripConfig.CalmSeconds + 0.1)
		ended()
		expect(asksIn(0.3)).toBe(1)
	end)

	it("asks for nothing more once it is let go", function()
		hold()
		letGo()
		expect(asksIn(2.5)).toBe(0)
	end)
end)

describe("Calm with the button held, when it took no charge", function()
	it("asks for nothing more when a friend had filled the bar before", function()
		hold()
		began()
		asksIn(TripConfig.CalmSeconds + 0.1)
		local full = table.clone(BAR) :: any
		full.value, full.at = TripConfig.SleepMax, harness.clock:now()
		ShopSteps.pushRaw(harness, { trip = { full } }, { "calm" })
		expect(asksIn(3)).toBe(0)
		expect(codes).toEqual({})
	end)

	it("does not begin another help by itself, since nobody here sees that bar", function()
		local calm = { endsAt = harness.clock:now() + TripConfig.CalmSeconds, targetUserId = 77 }
		ShopSteps.pushRaw(harness, { trip = {}, calm = calm })
		hold()
		asksIn(TripConfig.CalmSeconds + 0.1)
		ended()
		expect(asksIn(3)).toBe(0)
		expect(ctx.TripControls.isTooSoon()).toBe(false)
	end)

	it("counts the charges that came while it went on", function()
		hold()
		began()
		asksIn(1)
		ShopSteps.pushRaw(harness, { calmCharges = 4 })
		asksIn(TripConfig.CalmSeconds)
		ShopSteps.pushRaw(harness, { calmCharges = 3 }, { "calm" })
		expect(asksIn(3)).toBe(0)
	end)
end)

describe("Calm with the button held, when it cannot be", function()
	it("tells why once, and stops asking", function()
		harness.answers.CalmStart = function()
			return Result.fail("nothing_to_calm")
		end
		hold()
		expect(asksIn(2.5)).toBe(0)
		expect(codes).toEqual({ "nothing_to_calm" })
	end)

	it("does not wait for the second after one that ended well", function()
		began()
		asksIn(TripConfig.CalmSeconds + 0.1)
		paid()
		hold()
		expect(asksIn(3)).toBe(0)
	end)
end)
