--!strict
-- Tests for a capture whose last answer is late or never comes: Capture is let go of after a while, a late
-- refusal says nothing, and a beast the server did give shows in the arms because its state says so.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local CarrySteps = require(ReplicatedStorage.Tests.client.Controllers.Carry.CarrySteps)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- The UserId of the local player.
local LOCAL = 8000000001

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
-- The refusals the player was told about.
local refused: { string }
-- The answer of the server to CaptureFinish waits until this is true.
local released: boolean

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	refused = {}
	released = false
	ctx.Carry.CaptureRefused:Connect(function(code: string)
		table.insert(refused, code)
	end)
end)

afterEach(function()
	-- No answer is left waiting in a thread.
	released = true
	task.wait()
	ClientHarness.destroy(harness)
end)

-- Holds next to a beast to the end; `answer` is what the server says once released.
local function capture(answer: unknown): Model
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
	harness.answers.CaptureFinish = function()
		while not released do
			task.wait()
		end
		return answer
	end
	ClientHarness.check(harness)
	ctx.Carry.beginCapture()
	ClientHarness.advance(harness, TripConfig.CaptureHoldSeconds)
	expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureFinish" })
	return model
end

-- Lets the answer that waited arrive.
local function release()
	released = true
	task.wait()
	task.wait()
end

-- The server gives `model` to the local player, as its state tells every client.
local function give(model: Model)
	model:SetAttribute("State", "Carried")
	model:SetAttribute("Carrier", LOCAL)
	ClientHarness.character(harness, LOCAL, harness.here)
	ClientHarness.setCargo(harness, { model.Name })
	ClientHarness.check(harness)
end

describe("Carry without the answer to a capture", function()
	it("lets the player capture again after 8 s", function()
		capture(Result.ok(true))
		ClientHarness.advance(harness, 7)
		ctx.Carry.beginCapture()
		expect(#harness.sent).toBe(2)

		ClientHarness.advance(harness, 1)
		ctx.Carry.beginCapture()

		local names = ClientHarness.sentNames(harness)
		expect(names).toEqual({ "CaptureStart", "CaptureFinish", "CaptureStart" })
	end)

	it(
		"says nothing of a refusal that comes late, and does not cancel the capture after it",
		function()
			capture(Result.fail("not_available"))
			ClientHarness.advance(harness, 8)
			ctx.Carry.beginCapture()

			release()

			expect(refused).toEqual({})
			local names = ClientHarness.sentNames(harness)
			expect(names).toEqual({ "CaptureStart", "CaptureFinish", "CaptureStart" })
		end
	)

	it("does not ask again for a hold the server called too short too late", function()
		capture(Result.fail("too_soon"))
		ClientHarness.advance(harness, 8)

		release()
		ClientHarness.advance(harness, TripConfig.CaptureRetrySeconds)

		expect(refused).toEqual({})
		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureFinish" })
		ctx.Carry.beginCapture()
		expect(#harness.sent).toBe(3)
	end)
end)

describe("Carry of a beast whose answer is late", function()
	it("shows it in the arms as soon as the server's state says so", function()
		local model = capture(Result.ok(true))
		ClientHarness.advance(harness, 8)
		give(model)

		for _ = 1, 2 do
			local drawing = harness.viewRoot:FindFirstChild(model.Name, true)
			assert(drawing and drawing:IsA("Model"), "expected the beast to be drawn")
			harness.frame:Fire(1 / 60)
			CarrySteps.expectAtChest(drawing, harness.roots[LOCAL])
			expect(ctx.Carry.freeSlots()).toBe(0)
			expect(ctx.Carry.canCapture()).toBe(false)
			-- And the same once the answer arrives.
			release()
		end
		expect(refused).toEqual({})
	end)

	it("keeps no arm for one that was delivered before the answer came", function()
		local model = capture(Result.ok(true))
		ClientHarness.advance(harness, 8)
		give(model)
		ClientHarness.setCargo(harness, {})

		release()

		expect(ctx.Carry.freeSlots()).toBe(TripConfig.ArmSlots)
	end)
end)
