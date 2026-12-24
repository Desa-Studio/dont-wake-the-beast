--!strict
-- Tests for Stage: what a spec measures after `rest` no longer moves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local Window = require(StarterPlayer.StarterPlayerScripts.Client.UI.Primitives.Window)

local stage: ScreenGui
local window: Window.Handle

beforeEach(function()
	stage = Stage.mount()
	window = Window.new(stage, { title = "Rebirth", header = "gold" })
end)

afterEach(function()
	window.destroy()
	stage:Destroy()
end)

describe("Stage.rest", function()
	it("waits until a window that opens is at its own size and in its place", function()
		window.open()

		Stage.rest(stage)

		local content = window.instance:FindFirstChild("Content")
		assert(content and content:IsA("Frame"), "expected what a window moves")
		local scale = content:FindFirstChildOfClass("UIScale")
		assert(scale, "expected the scale of a window")
		expect({ scale = scale.Scale, offset = content.Position.Y.Offset }).toEqual({
			scale = 1,
			offset = 0,
		})
	end)

	it("does not wait for a window that is closed", function()
		window.open()
		window.close()
		expect(Stage.waitFor(function()
			return not window.instance.Visible
		end)).toBe(true)

		local start = os.clock()
		Stage.rest(stage)

		expect(os.clock() - start).toBeLessThan(1)
	end)
end)
