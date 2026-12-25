--!strict
-- Tests for Windows: a window ends as the last press says, also when two presses land in one frame, as in a
-- stutter, while it still moves from the one before. Primitives/Window.spec tests the rest of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

-- Longer than any animation of a window.
local SETTLED = 0.6
local WHOLE = { isShown = true, scale = 1, offset = 0 }

local Window: typeof(require(UI.Primitives.Window))
local root: ScreenGui
local window: typeof(Window.new(root, { title = "Pen", header = "blue" }))

beforeEach(function()
	jest.resetModules()
	Window = require(UI.Primitives.Window)
	root = Stage.mount()
	window = Window.new(root, { title = "Pen", header = "blue" })
end)

afterEach(function()
	window.destroy()
	root:Destroy()
end)

local function contentOf(): GuiObject
	return assert(window.instance:FindFirstChild("Content"), "expected its content") :: GuiObject
end

local function scaleOf(): UIScale
	return assert(contentOf():FindFirstChildOfClass("UIScale"), "expected its scale")
end

-- Until the move that was just asked for is on its way.
local function halfway()
	Stage.startsToMove(function(): number
		return scaleOf().Scale
	end)
end

-- How the window ends once everything has settled: whether it shows, how big and how far down.
local function rest(): { [string]: unknown }
	Stage.playOut(SETTLED)
	local content, scale = contentOf(), scaleOf()
	return {
		isShown = window.instance.Visible,
		scale = math.round(scale.Scale * 100) / 100,
		offset = math.round(content.Position.Y.Offset),
	}
end

describe("A window pressed twice in one frame", function()
	it("ends whole and in its place when it is closed and opened while it opens", function()
		window.open()
		halfway()
		window.close()
		window.open()
		expect(rest()).toEqual(WHOLE)
	end)

	it("ends hidden when it is opened and closed while it closes", function()
		window.open()
		Stage.playOut(SETTLED)
		window.close()
		halfway()
		window.open()
		window.close()
		expect(rest().isShown).toBe(false)
	end)

	it("ends as the last press says from rest too, and still works afterwards", function()
		window.open()
		window.close()
		expect(rest().isShown).toBe(false)
		window.open()
		expect(rest()).toEqual(WHOLE)
		window.close()
		window.open()
		expect(rest()).toEqual(WHOLE)
		window.close()
		expect(rest().isShown).toBe(false)
	end)
end)
