--!strict
-- Tests for Layers.text: the largest size of a text follows the scale it is drawn at.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Layers = require(UI.Primitives.Layers)
local Theme = require(UI.Theme)

local SIZE = 20

local root: ScreenGui
local scale: UIScale
local text: Layers.Text

-- The px of the letters, which are on one line, once `value` is the scale over the text.
local function lettersAt(value: number): number
	scale.Scale = value
	task.wait()
	task.wait()
	return text.front.TextBounds.Y
end

beforeEach(function()
	root = Stage.mount()
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(300, 40)
	holder.Parent = root
	scale = Instance.new("UIScale")
	scale.Parent = holder
	text = Layers.text(holder, {
		name = "Text",
		text = "Need 400 more",
		font = Theme.Fonts.Heavy,
		size = SIZE,
		stroke = 2,
		tint = Theme.Colors.StrokeDark,
		extruded = true,
	})
	text.box.Size = UDim2.fromScale(1, 1)
end)

afterEach(function()
	root:Destroy()
end)

describe("Layers.text", function()
	it("grows with the scale of a big screen, and its offset copy with it", function()
		expect(lettersAt(1)).toBe(SIZE)
		expect(lettersAt(1.65)).toBe(SIZE * 1.65)
		local copy = assert(text.shadow, "expected the offset copy")
		expect(copy.TextBounds.Y).toBe(SIZE * 1.65)
		expect(lettersAt(1)).toBe(SIZE)
	end)

	it("keeps its size on a small screen, where it has to be read too", function()
		expect(lettersAt(0.8)).toBe(SIZE)
	end)
end)
