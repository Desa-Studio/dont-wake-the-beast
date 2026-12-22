--!strict
-- Tests for Pulse: the one way a screen starts and stops a pulse of Motion on a piece it holds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local STEP = 0.1
local THICKNESS = 3

local root: ScreenGui

beforeEach(function()
	jest.resetModules()
	root = Stage.mount()
end)

afterEach(function()
	root:Destroy()
end)

-- A scale and an outline, each on a frame drawn on the stage.
local function targets(): (UIScale, UIStroke)
	local scaled, outlined = Instance.new("Frame"), Instance.new("Frame")
	scaled.Parent, outlined.Parent = root, root
	local scale = Instance.new("UIScale")
	scale.Parent = scaled
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = THICKNESS
	stroke.Parent = outlined
	return scale, stroke
end

describe("Pulse.toggle", function()
	it("starts one pulse, does not stack a second and stops when told", function()
		local Motion = require(UI.Motion)
		local Pulse = require(UI.Motion.Pulse)
		local frame = Signal.new()
		Motion.start(frame)
		local scale, stroke = targets()
		local scaleHolder: { stopPulse: (() -> ())? } = {}
		local strokeHolder: { stopPulse: (() -> ())? } = {}

		Pulse.toggle(scaleHolder, scale, true)
		Pulse.toggle(strokeHolder, stroke, true)
		Pulse.toggle(scaleHolder, scale, true)
		Pulse.toggle(strokeHolder, stroke, true)
		local running = Motion.activeCount()
		frame:Fire(STEP)
		local grown = scale.Scale > 1 and stroke.Thickness > THICKNESS
		Pulse.toggle(scaleHolder, scale, false)
		Pulse.toggle(strokeHolder, stroke, false)
		Pulse.toggle(scaleHolder, scale, false)

		expect(running).toBe(2)
		expect(grown).toBe(true)
		expect(Motion.activeCount()).toBe(0)
		expect(scale.Scale).toBe(1)
		expect(stroke.Thickness).toBe(THICKNESS)
		expect(scaleHolder.stopPulse).toBeNil()
		expect(strokeHolder.stopPulse).toBeNil()
	end)
end)
