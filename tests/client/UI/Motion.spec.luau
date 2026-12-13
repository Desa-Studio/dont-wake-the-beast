--!strict
-- Tests for Motion: one loop moves everything that spins or pulses in the interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)

local STEP = 0.1

local Motion: typeof(require(UI.Motion))
local frame: Packages.Signal<number>

beforeEach(function()
	jest.resetModules()
	Motion = require(UI.Motion)
	frame = Signal.new()
end)

describe("Motion loop", function()
	it("Motion drives every spinning and pulsing instance from one connection", function()
		local first, second = Instance.new("Frame"), Instance.new("Frame")
		local scale, stroke = Instance.new("UIScale"), Instance.new("UIStroke")
		stroke.Thickness = 3

		Motion.start(frame)
		Motion.spin(first)
		Motion.spin(second)
		Motion.pulse(scale)
		Motion.pulse(stroke)
		-- Starting twice must not add a second loop.
		Motion.start(frame)
		frame:Fire(STEP)

		expect(#frame:GetConnections()).toBe(1)
		expect(Motion.activeCount()).toBe(4)
		expect(first.Rotation).toBeCloseTo(Theme.Motion.SpinSpeed * STEP, 3)
		expect(second.Rotation).toBeCloseTo(Theme.Motion.SpinSpeed * STEP, 3)
		expect(scale.Scale).toBeGreaterThan(1)
		expect(stroke.Thickness).toBeGreaterThan(3)
	end)

	it("stops its loop when stopped and starts again on a single connection", function()
		local spinning = Instance.new("Frame")
		Motion.spin(spinning)

		local stop = Motion.start(frame)
		stop()
		frame:Fire(STEP)
		expect(#frame:GetConnections()).toBe(0)
		expect(spinning.Rotation).toBe(0)

		Motion.start(frame)
		frame:Fire(STEP)
		expect(#frame:GetConnections()).toBe(1)
		expect(spinning.Rotation).toBeCloseTo(Theme.Motion.SpinSpeed * STEP, 3)
	end)

	it("moves nothing before it starts", function()
		local spinning = Instance.new("Frame")

		Motion.spin(spinning)
		frame:Fire(STEP)

		expect(#frame:GetConnections()).toBe(0)
		expect(spinning.Rotation).toBe(0)
	end)
end)

describe("Motion registrations", function()
	it("stops moving an instance once its registration is released", function()
		local spinning, pulsing = Instance.new("Frame"), Instance.new("UIStroke")
		pulsing.Thickness = 3
		Motion.start(frame)
		local stopSpin = Motion.spin(spinning)
		local stopPulse = Motion.pulse(pulsing)
		frame:Fire(STEP)

		stopSpin()
		stopPulse()
		local rotation = spinning.Rotation
		frame:Fire(STEP)

		expect(Motion.activeCount()).toBe(0)
		expect(spinning.Rotation).toBe(rotation)
		-- A pulse gives back the value it started from.
		expect(pulsing.Thickness).toBe(3)
	end)

	it("keeps the others moving when one in the middle is released", function()
		local frames = { Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame") }
		Motion.start(frame)
		local stops = {}
		for index, spinning in frames do
			stops[index] = Motion.spin(spinning)
		end

		stops[2]()
		-- Releasing twice is harmless.
		stops[2]()
		frame:Fire(STEP)

		expect(Motion.activeCount()).toBe(2)
		expect(frames[1].Rotation).toBeCloseTo(Theme.Motion.SpinSpeed * STEP, 3)
		expect(frames[2].Rotation).toBe(0)
		expect(frames[3].Rotation).toBeCloseTo(Theme.Motion.SpinSpeed * STEP, 3)
	end)
end)
