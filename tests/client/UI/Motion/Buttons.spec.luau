--!strict
-- Tests for Buttons: a button ends at the size of what the player did last, also when several of its events
-- land in one frame, as in a stutter, while it still moves. Primitives/Button.spec tests the rest of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Buttons = require(UI.Motion.Buttons)
local Theme = require(UI.Theme)

local TIMING = Theme.Motion
-- Longer than any motion of a button, and less than the shortest one.
local SETTLED = 0.6
local HALFWAY = 0.02

local root: ScreenGui
local trove: typeof(Trove.new())
local scale: UIScale
local motion: Buttons.ButtonMotion

beforeEach(function()
	root = Stage.mount()
	trove = Trove.new()
	local button = Instance.new("TextButton")
	scale = Instance.new("UIScale")
	scale.Parent = button
	button.Parent = root
	motion = Buttons.bind({ instance = button, scale = scale, trove = trove })
end)

afterEach(function()
	trove:Destroy()
	root:Destroy()
end)

local function rest(): number
	task.wait(SETTLED)
	return math.round(scale.Scale * 1000) / 1000
end

describe("A button the pointer crosses in one frame", function()
	it("ends at rest when the pointer crosses it while it still shrinks", function()
		motion.hover(true)
		task.wait(SETTLED)
		motion.hover(false)
		task.wait(HALFWAY)
		motion.hover(true)
		motion.hover(false)
		expect(rest()).toBe(1)
	end)

	it("ends grown when the pointer leaves and comes back while it still grows", function()
		motion.hover(true)
		task.wait(HALFWAY)
		motion.hover(false)
		motion.hover(true)
		expect(rest()).toBe(TIMING.HoverScale)
	end)
end)

describe("A button pressed or released twice in one frame", function()
	it("ends grown when it is pressed and released while it still springs back", function()
		motion.hover(true)
		motion.press()
		task.wait(SETTLED)
		motion.release()
		task.wait(HALFWAY)
		motion.press()
		motion.release()
		expect(rest()).toBe(TIMING.HoverScale)
	end)

	it("ends pressed when it is released and pressed while it still sinks", function()
		motion.press()
		task.wait(HALFWAY)
		motion.release()
		motion.press()
		expect(rest()).toBe(TIMING.PressScale)
	end)

	it("ends at rest after a tap of a finger and a reset in one frame", function()
		motion.hover(true)
		task.wait(HALFWAY)
		motion.press()
		motion.release()
		motion.hover(false)
		expect(rest()).toBe(1)
		motion.hover(true)
		task.wait(HALFWAY)
		motion.hover(true)
		motion.reset()
		expect(rest()).toBe(1)
	end)
end)
