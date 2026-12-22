--!strict
-- Tests for Carry: the local player captures by holding Capture, with the hold counted from the
-- server's ok. Carry/Follow.spec covers the carried beasts' drawings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local HOLD = TripConfig.CaptureHoldSeconds
-- How long the fake server takes to answer CaptureStart.
local LATENCY = 0.5

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local progress: { number }

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	progress = {}
	ctx.Carry.CaptureProgress:Connect(function(value: number)
		table.insert(progress, value)
	end)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("Carry slots", function()
	it("freeSlots counts the arms the cargo leaves free", function()
		expect(ctx.Carry.freeSlots()).toBe(TripConfig.ArmSlots)

		ClientHarness.setCargo(harness, { "beast-1" })

		expect(ctx.Carry.freeSlots()).toBe(TripConfig.ArmSlots - 1)
	end)
end)

-- A sleeping beast in reach, whose CaptureStart the fake server answers after LATENCY.
local function beastInReach(): string
	local model = ClientHarness.beast(harness, "Sleeping", Vector3.new(3, 0, 0))
	harness.answers.CaptureStart = function()
		harness.clock:advance(LATENCY)
		return { ok = true, value = true }
	end
	ClientHarness.check(harness)
	return model.Name
end

describe("Carry capture hold", function()
	it("sends CaptureStart, then CaptureFinish once the hold has passed since the ok", function()
		local beastId = beastInReach()

		ctx.Carry.beginCapture()
		expect(harness.sent[1].name).toBe("CaptureStart")
		expect(harness.sent[1].args).toEqual({ beastId = beastId })

		-- The press was LATENCY ago: a hold counted from it would be over, one from the ok is not.
		ClientHarness.advance(harness, HOLD - LATENCY / 2)
		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart" })
		ClientHarness.advance(harness, LATENCY)
		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureFinish" })
		expect(harness.sent[2].args).toEqual({ beastId = beastId })
	end)

	it("fills the progress over the hold and empties it when the capture ends", function()
		beastInReach()

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD / 2)
		expect(progress[#progress]).toBeCloseTo(0.5)
		ClientHarness.advance(harness, HOLD)

		expect(progress[#progress]).toBe(0)
	end)
end)

describe("Carry capture retry", function()
	it("asks again once, with a new request, when the server answers too_soon", function()
		beastInReach()
		harness.answers.CaptureFinish = function()
			return { ok = false, code = "too_soon" }
		end

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD)
		ClientHarness.advance(harness, TripConfig.CaptureRetrySeconds)
		ClientHarness.advance(harness, TripConfig.CaptureRetrySeconds)

		local names = ClientHarness.sentNames(harness)
		-- The server still holds the capture after a too_soon: the last one is cancelled there.
		expect(names).toEqual({ "CaptureStart", "CaptureFinish", "CaptureFinish", "CaptureCancel" })
		expect(harness.sent[2].opId).never.toBe(harness.sent[3].opId)
		expect(progress[#progress]).toBe(0)
	end)
end)

describe("Carry capture release", function()
	it("sends CaptureCancel and drops the progress on a release before the hold ends", function()
		beastInReach()

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD / 2)
		ctx.Carry.endCapture()
		ClientHarness.advance(harness, HOLD)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureCancel" })
		expect(harness.sent[2].args).toEqual({})
		expect(progress[#progress]).toBe(0)
	end)

	it("resets when the server refuses CaptureStart", function()
		beastInReach()
		harness.answers.CaptureStart = function()
			return { ok = false, code = "too_far" }
		end

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD * 2)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart" })
		expect(ctx.Carry.canCapture()).toBe(true)
	end)
end)

describe("Carry capture edges", function()
	it("cancels once the ok arrives when released while CaptureStart is on its way", function()
		beastInReach()
		harness.answers.CaptureStart = function()
			task.wait()
			return { ok = true, value = true }
		end

		ctx.Carry.beginCapture()
		ctx.Carry.endCapture()
		task.wait()
		task.wait()

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureCancel" })
	end)

	it("holds a Loose beast for the shorter time of the rules", function()
		ClientHarness.beast(harness, "Loose", Vector3.new(3, 0, 0))
		ClientHarness.check(harness)

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, TripConfig.LooseHoldSeconds)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureFinish" })
	end)
end)

-- Makes the fake server hold every CaptureStart until the test lets its answer go, and returns
-- the waiting answers in the order they were asked.
local function holdStarts(): { thread }
	local waiting: { thread } = {}
	harness.answers.CaptureStart = function()
		table.insert(waiting, coroutine.running())
		coroutine.yield()
		return { ok = true, value = true }
	end
	return waiting
end

describe("Carry capture stale answers", function()
	it("does not cancel a newer capture when the ok of a released one arrives late", function()
		beastInReach()
		local waiting = holdStarts()

		ctx.Carry.beginCapture()
		ctx.Carry.endCapture()
		ctx.Carry.beginCapture()
		task.spawn(waiting[1])
		task.spawn(waiting[2])
		ClientHarness.advance(harness, HOLD)

		local names = ClientHarness.sentNames(harness)
		expect(names).toEqual({ "CaptureStart", "CaptureStart", "CaptureFinish" })
	end)
end)

-- Answers every CaptureFinish with the failure `code`.
local function refuseFinish(code: string)
	harness.answers.CaptureFinish = function()
		return { ok = false, code = code }
	end
end

describe("Carry capture refused at the finish", function()
	it("cancels on the server when CaptureFinish is refused", function()
		beastInReach()
		refuseFinish("too_far")

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD)

		local names = ClientHarness.sentNames(harness)
		expect(names).toEqual({ "CaptureStart", "CaptureFinish", "CaptureCancel" })
	end)

	it("sends no cancel when the server already holds no capture", function()
		beastInReach()
		refuseFinish("no_capture")

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureFinish" })
	end)
end)

describe("Carry capture when things change", function()
	it("cancels the hold when the beast is no longer in reach", function()
		beastInReach()

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD / 4)
		harness.ownPosition = harness.here + Vector3.new(40, 0, 0)
		ClientHarness.check(harness)
		ClientHarness.advance(harness, HOLD)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureCancel" })
		expect(progress[#progress]).toBe(0)
	end)

	it("cancels the hold when the local character goes", function()
		beastInReach()

		ctx.Carry.beginCapture()
		ClientHarness.advance(harness, HOLD / 4)
		harness.ownPosition = nil
		ClientHarness.check(harness)
		ClientHarness.advance(harness, HOLD)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureCancel" })
		expect(progress[#progress]).toBe(0)
	end)
end)

-- Presses or releases Capture the way a device would, through a binding a script can fire.
local function pressCapture(down: boolean)
	local action = harness.inputOwner:FindFirstChild("Capture", true)
	assert(action and action:IsA("InputAction"), "expected the Capture action")
	local binding = Instance.new("InputBinding")
	binding.Type = Enum.InputBindingType.Scriptable
	binding.Parent = action
	binding:Fire(down)
	task.wait()
	binding:Destroy()
end

describe("Carry capture input", function()
	it("captures with the Capture action of Input, whatever the device", function()
		beastInReach()

		pressCapture(true)
		pressCapture(false)

		expect(ClientHarness.sentNames(harness)).toEqual({ "CaptureStart", "CaptureCancel" })
	end)

	it("can capture only with a beast in reach and a free arm", function()
		expect(ctx.Carry.canCapture()).toBe(false)
		beastInReach()
		expect(ctx.Carry.canCapture()).toBe(true)

		ClientHarness.setCargo(harness, { "beast-1" })

		expect(ctx.Carry.canCapture()).toBe(false)
	end)
end)

-- A beast in the arms of somebody with a character, and what Carry asked BeastView for it: the
-- drawings and the clips they then play, in order.
local function watched(size: string?): (Model, { ClientContext.DrawingSpec }, { string })
	local asked: { ClientContext.DrawingSpec }, played: { string } = {}, {}
	-- Reason: the interface of a peer is read-only; the spy goes in the module itself.
	local view = ctx.BeastView :: any
	local build, play = view.buildDrawing, view.playDrawing
	view.buildDrawing = function(spec: ClientContext.DrawingSpec): Model
		table.insert(asked, spec)
		return build(spec)
	end
	view.playDrawing = function(drawing: Model, clip: string)
		table.insert(played, clip)
		play(drawing, clip)
	end
	local model = ClientHarness.beast(harness, "Carried", Vector3.new(40, 0, 0))
	model:SetAttribute("Size", size)
	model:SetAttribute("Carrier", 8000000002)
	ClientHarness.character(harness, 8000000002, harness.here)
	ClientHarness.check(harness)
	return model, asked, played
end

describe("Carry clips", function()
	it("asks for the drawing with its size", function()
		local _, asked = watched("Large")

		expect(#asked).toBe(1)
		expect(asked[1].size).toBe("Large")
		expect(asked[1].clip).toBe("Sleep")
	end)

	it("plays Stir while the beast is restless", function()
		local model, _, played = watched(nil)

		model:SetAttribute("Mood", "Restless")
		task.wait()
		expect(played[#played]).toBe("Stir")

		model:SetAttribute("Mood", "Asleep")
		task.wait()
		expect(played[#played]).toBe("Sleep")
	end)

	it("plays Awake only in the cart", function()
		local model, _, played = watched(nil)

		model:SetAttribute("Mood", "Awake")
		task.wait()
		expect(played[#played]).toBe("Stir")

		model:SetAttribute("CartSlot", 1)
		task.wait()
		expect(played[#played]).toBe("Awake")
	end)
end)
