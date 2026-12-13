--!strict
-- Tests for Motion: one loop moves everything that spins or pulses in the interface, as long as
-- it is drawn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Packages = require(ReplicatedStorage.Shared.Types.Packages)

local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Theme = require(UI.Theme)

local STEP = 0.1
local CHECK = Theme.Motion.VisibilityCheckSeconds

local Motion: typeof(require(UI.Motion))
local frame: Packages.Signal<number>
local root: ScreenGui

-- A frame drawn on the stage, which the loop counts as shown.
local function shownFrame(): Frame
	local shown = Instance.new("Frame")
	shown.Parent = root
	return shown
end

-- An outline of `thickness` on a frame drawn on the stage.
local function shownStroke(thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Parent = shownFrame()
	return stroke
end

beforeEach(function()
	jest.resetModules()
	Motion = require(UI.Motion)
	frame = Signal.new()
	root = Stage.mount()
end)

afterEach(function()
	root:Destroy()
end)

describe("Motion loop", function()
	it("Motion drives every spinning and pulsing instance from one connection", function()
		local first, second = shownFrame(), shownFrame()
		local scale, stroke = Instance.new("UIScale"), shownStroke(3)
		scale.Parent = shownFrame()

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
		local spinning = shownFrame()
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
		local spinning = shownFrame()

		Motion.spin(spinning)
		frame:Fire(STEP)

		expect(#frame:GetConnections()).toBe(0)
		expect(spinning.Rotation).toBe(0)
	end)
end)

describe("Motion registrations", function()
	it("stops moving an instance once its registration is released", function()
		local spinning, pulsing = shownFrame(), shownStroke(3)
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
		local frames = { shownFrame(), shownFrame(), shownFrame() }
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

describe("Motion visibility", function()
	it("does not turn or pulse an instance that is hidden", function()
		local hidden = shownFrame()
		hidden.Visible = false
		-- The outline sits on a drawn frame inside a hidden one: its parent is not drawn either.
		local holder = shownFrame()
		holder.Visible = false
		local inner = Instance.new("Frame")
		inner.Parent = holder
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Parent = inner

		Motion.start(frame)
		Motion.spin(hidden)
		Motion.pulse(stroke)
		frame:Fire(CHECK)
		frame:Fire(STEP)
		frame:Fire(STEP)

		expect(Motion.activeCount()).toBe(2)
		expect(hidden.Rotation).toBe(0)
		expect(stroke.Thickness).toBe(3)
	end)

	it("moves it again once it is shown", function()
		local hidden = shownFrame()
		hidden.Visible = false
		Motion.start(frame)
		Motion.spin(hidden)
		frame:Fire(CHECK)
		expect(hidden.Rotation).toBe(0)

		hidden.Visible = true
		frame:Fire(CHECK)

		expect(hidden.Rotation).toBeCloseTo(Theme.Motion.SpinSpeed * CHECK, 3)
	end)
end)
