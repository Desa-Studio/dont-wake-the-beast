--!strict
-- Tests for ProgressBar: a bar is built once and follows its value by moving its fill.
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

local ProgressBar: typeof(require(UI.Primitives.ProgressBar))
local Motion: typeof(require(UI.Motion))
local root: ScreenGui

local function fillOf(instance: Instance): Frame
	local fill = instance:FindFirstChild("Fill", true)
	assert(fill and fill:IsA("Frame"), "expected the bar to have a Frame named Fill")
	return fill
end

beforeEach(function()
	jest.resetModules()
	ProgressBar = require(UI.Primitives.ProgressBar)
	Motion = require(UI.Motion)
	root = Stage.mount()
end)

afterEach(function()
	root:Destroy()
end)

describe("ProgressBar", function()
	it("ProgressBar.setValue moves the fill without creating instances", function()
		local bar = ProgressBar.new(root, { tone = "calm" })
		local fill = fillOf(bar.instance)
		local before = #bar.instance:GetDescendants()

		bar.setValue(0.25)
		expect(fill.Size.X.Scale).toBeCloseTo(0.25, 5)

		bar.setValue(0.8)
		expect(fill.Size.X.Scale).toBeCloseTo(0.8, 5)
		expect(#bar.instance:GetDescendants()).toBe(before)
	end)

	it("keeps the fill inside the bar for a value outside 0..1", function()
		local bar = ProgressBar.new(root, { tone = "warn" })
		local fill = fillOf(bar.instance)

		bar.setValue(7)
		expect(fill.Size.X.Scale).toBe(1)

		bar.setValue(-1)
		expect(fill.Size.X.Scale).toBe(0)
	end)

	it("refuses a tone the Theme does not have", function()
		-- Reason: the type forbids the tone a caller outside strict mode could still pass.
		local props: any = { tone = "loud" }

		expect(function()
			ProgressBar.new(root, props)
		end).toThrow("unknown tone")
	end)

	it("writes its text over the bar without creating instances", function()
		local bar = ProgressBar.new(root, { tone = "calm" })
		local before = #bar.instance:GetDescendants()

		bar.setText("12/40")

		local value = bar.instance:FindFirstChild("Text", true)
		assert(value and value:IsA("TextLabel"), "expected a TextLabel named Text")
		expect(value.Text).toBe("12/40")
		expect(#bar.instance:GetDescendants()).toBe(before)
	end)
end)

describe("ProgressBar tones", function()
	it("pulses only in the tones that ask for attention", function()
		local frame: Packages.Signal<number> = Signal.new()
		Motion.start(frame)

		local calm = ProgressBar.new(root, { tone = "calm" })
		expect(Motion.activeCount()).toBe(0)

		local danger = ProgressBar.new(root, { tone = "danger" })
		expect(Motion.activeCount()).toBe(1)

		calm.destroy()
		danger.destroy()
		expect(Motion.activeCount()).toBe(0)
	end)

	it("setTone changes the fill without new instances", function()
		local bar = ProgressBar.new(root, { tone = "calm" })
		local gradient = fillOf(bar.instance):FindFirstChildWhichIsA("UIGradient")
		local before = #bar.instance:GetDescendants()

		bar.setTone("danger")
		expect(gradient and gradient.Color == Theme.Colors.Tones.danger.Fill).toBe(true)
		expect(Motion.activeCount()).toBe(1)

		bar.setTone("calm")
		expect(Motion.activeCount()).toBe(0)
		expect(#bar.instance:GetDescendants()).toBe(before)
	end)
end)
