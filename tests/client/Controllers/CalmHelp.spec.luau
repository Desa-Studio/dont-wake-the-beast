--!strict
-- Tests for what follows a help to another player: what their beast shows, its Mood, says whether a press asks for
-- another Calm at once (spec 012, AM).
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

local ANA, BEN = 8000000002, 8000000003

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	harness.answers.CalmStart = function()
		return Result.ok(true)
	end
	ShopSteps.pushRaw(harness, { calmCharges = 3 })
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- Has `userId` carry a beast in `mood`, `studs` away; returns its model.
local function carrier(userId: number, studs: number, mood: string): Model
	local offset = Vector3.new(0, 0, studs)
	local model = ClientHarness.beast(harness, "Carried", offset)
	model:SetAttribute("Mood", mood)
	model:SetAttribute("Carrier", userId)
	ClientHarness.character(harness, userId, harness.here + offset)
	ClientHarness.check(harness)
	return model
end

-- Lets `seconds` go by, a tenth at a time, and returns how many times a Calm was asked for meanwhile.
local function asksIn(seconds: number): number
	local before = #harness.sent
	for _ = 1, math.round(seconds * 10) do
		ClientHarness.advance(harness, 0.1)
		task.wait()
	end
	return #harness.sent - before
end

-- The player holds the button and helps ANA for as long as a Calm takes. The news of its end come after.
local function helpAna()
	ctx.Input.ActionBegan:Fire("Calm")
	local endsAt = harness.clock:now() + TripConfig.CalmSeconds
	ShopSteps.pushRaw(harness, { calm = { endsAt = endsAt, targetUserId = ANA } })
	asksIn(TripConfig.CalmSeconds + 0.1)
end

local function letGoAndPress(): number
	ctx.Input.ActionEnded:Fire("Calm")
	local before = #harness.sent
	ctx.Input.ActionBegan:Fire("Calm")
	task.wait()
	return #harness.sent - before
end

describe("A help that ended without taking a charge", function()
	it("goes on for who holds the button while the beast still needs it", function()
		carrier(ANA, 4, "Restless")
		helpAna()
		ShopSteps.pushRaw(harness, {}, { "calm" })
		expect(asksIn(0.3)).toBe(1)
	end)

	it("is over when the beast sleeps: a press asks for nothing for a moment", function()
		carrier(ANA, 4, "Asleep")
		helpAna()
		ShopSteps.pushRaw(harness, {}, { "calm" })
		expect(ctx.TripControls.isTooSoon()).toBe(true)
		expect(letGoAndPress()).toBe(0)
		ctx.Input.ActionEnded:Fire("Calm")
		asksIn(TripConfig.CalmAgainSeconds + 0.1)
		expect(letGoAndPress()).toBe(1)
	end)
end)

describe("A help that took a charge", function()
	it("does not make another player in need wait", function()
		local ana = carrier(ANA, 4, "Restless")
		carrier(BEN, 6, "Restless")
		helpAna()
		ShopSteps.pushRaw(harness, { calmCharges = 2 }, { "calm" })
		expect(ctx.TripControls.isTooSoon()).toBe(true)
		ana:Destroy()
		task.wait()
		ClientHarness.check(harness)
		expect(ctx.TripControls.helpTarget()).toBe(BEN)
		expect(ctx.TripControls.isTooSoon()).toBe(false)
		expect(letGoAndPress()).toBe(1)
	end)

	it("is over for that one, whose beast may still look restless for a moment", function()
		carrier(ANA, 4, "Restless")
		helpAna()
		ShopSteps.pushRaw(harness, { calmCharges = 2 }, { "calm" })
		expect(letGoAndPress()).toBe(0)
	end)

	it("is over too beside another one whose beast sleeps well", function()
		local ana = carrier(ANA, 4, "Restless")
		carrier(BEN, 6, "Asleep")
		helpAna()
		ShopSteps.pushRaw(harness, { calmCharges = 2 }, { "calm" })
		ana:Destroy()
		task.wait()
		ClientHarness.check(harness)
		expect(ctx.TripControls.helpTarget()).toBe(BEN)
		expect(letGoAndPress()).toBe(0)
	end)
end)
