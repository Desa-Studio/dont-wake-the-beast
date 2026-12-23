--!strict
-- Tests for Toast: short messages that show on a stack built once and reuse its rows.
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
local Theme = require(UI.Theme)

local Toast: typeof(require(UI.Primitives.Toast))
local root: ScreenGui

-- The texts of the toasts the player can see, in no particular order.
local function visibleTexts(stack: Instance): { string }
	local texts = {}
	for _, row in stack:GetChildren() do
		if row:IsA("GuiObject") and row.Visible then
			local label = row:FindFirstChild("Text", true)
			assert(label and label:IsA("TextLabel"), "expected a TextLabel named Text")
			table.insert(texts, label.Text)
		end
	end
	table.sort(texts)
	return texts
end

-- The scale of the toast that says `text`.
local function scaleOf(stack: Instance, text: string): UIScale
	for _, label in stack:GetDescendants() do
		if label:IsA("TextLabel") and label.Name == "Text" and label.Text == text then
			local row = label:FindFirstAncestor("Toast")
			local scale = row and row:FindFirstChild("Scale")
			assert(scale and scale:IsA("UIScale"), "expected the scale of the toast")
			return scale
		end
	end
	error(`no toast says {text}`)
end

beforeEach(function()
	jest.resetModules()
	Toast = require(UI.Primitives.Toast)
	root = Stage.mount()
end)

afterEach(function()
	root:Destroy()
end)

describe("Toast", function()
	it("shows a message on the stack", function()
		local toasts = Toast.new(root, {})
		expect(visibleTexts(toasts.instance)).toEqual({})

		Toast.show("Beast delivered", "good")

		expect(visibleTexts(toasts.instance)).toEqual({ "Beast delivered" })
	end)

	it("reuses its rows: the oldest message gives way and no instance is created", function()
		local toasts = Toast.new(root, {})
		local before = #toasts.instance:GetDescendants()

		for index = 1, Theme.Sizes.Toast.Rows + 1 do
			Toast.show(`Message {index}`, "info")
		end

		local texts = visibleTexts(toasts.instance)
		expect(#texts).toBe(Theme.Sizes.Toast.Rows)
		expect(table.find(texts, "Message 1")).toBeNil()
		expect(table.find(texts, `Message {Theme.Sizes.Toast.Rows + 1}`)).never.toBeNil()
		expect(#toasts.instance:GetDescendants()).toBe(before)
	end)

	it("hides a message once its time is over", function()
		local toasts = Toast.new(root, { seconds = 0.05 })

		Toast.show("Short", "bad")

		local function isEmpty(): boolean
			return #visibleTexts(toasts.instance) == 0
		end
		expect(Stage.waitFor(isEmpty)).toBe(true)
	end)
end)

describe("Toast of what is already said", function()
	it("shows two equal toasts once", function()
		local toasts = Toast.new(root, {})

		Toast.show("Not enough coins!", "bad")
		Toast.show("Got it!", "good")
		Toast.show("Not enough coins!", "bad")

		expect(visibleTexts(toasts.instance)).toEqual({ "Got it!", "Not enough coins!" })
	end)

	it("gives the one that is said again its whole time", function()
		local toasts = Toast.new(root, { seconds = 0.3 })

		Toast.show("Again", "bad")
		task.wait(0.2)
		Toast.show("Again", "bad")
		task.wait(0.2)

		expect(visibleTexts(toasts.instance)).toEqual({ "Again" })
	end)
end)

describe("Toast on a row that is leaving", function()
	it("comes in whole and leaves in its turn", function()
		-- Longer than it takes to come in.
		local seconds = Theme.Motion.ToastIn.Time * 2
		local toasts = Toast.new(root, { seconds = seconds })
		-- One at a time, as on a phone with cargo: the second one takes the row of the first.
		toasts.setPlace(300, 16, 1)
		Toast.show("First", "bad")
		task.wait(seconds + Theme.Motion.ToastOut.Time / 2)

		Toast.show("Second", "good")
		local scale = scaleOf(toasts.instance, "Second")
		expect(Stage.settle(function()
			return scale.Scale
		end, 1)).toBeCloseTo(1, 3)
		expect(visibleTexts(toasts.instance)).toEqual({ "Second" })

		local isGone = Stage.waitFor(function()
			return #visibleTexts(toasts.instance) == 0
		end)
		expect(isGone).toBe(true)
	end)
end)

describe("Toast on a row that was busy before", function()
	it("leaves in its turn after one that was taken away in the frame it began to leave", function()
		local toasts = Toast.new(root, { seconds = 0.1 })
		for index = 1, 3 do
			toasts.setPlace(300, 16, 3)
			Toast.show(`Old {index}`, "info")
			Toast.show(`Last {index}`, "info")
			-- Cargo leaves room for one just as both begin to leave.
			task.delay(0.1, toasts.setPlace, 300, 16, 1, 0)
			task.wait(0.2)
			Toast.show(`New {index}`, "good")
			task.wait(0.15)
		end

		local isGone = Stage.waitFor(function()
			return #visibleTexts(toasts.instance) == 0
		end)
		expect(isGone).toBe(true)
	end)

	it("does the same time after time", function()
		local toasts = Toast.new(root, { seconds = 0.1 })
		toasts.setPlace(300, 16, 1)
		for index = 1, 4 do
			Toast.show(`Message {index}`, "info")
			task.wait(0.1 + Theme.Motion.ToastOut.Time / 2)
		end

		local isGone = Stage.waitFor(function()
			return #visibleTexts(toasts.instance) == 0
		end)
		expect(isGone).toBe(true)
	end)
end)

describe("Toast lifetime", function()
	it("does nothing when a retained handle shows a message after destroy", function()
		local toasts = Toast.new(root, { seconds = 0.05 })
		local rows = toasts.instance:GetChildren()

		toasts.destroy()
		toasts.show("Late", "info")
		task.wait(0.1)

		for _, row in rows do
			if row:IsA("GuiObject") then
				expect(row.Visible).toBe(false)
			end
		end
	end)

	it("shows on the stack created last and nowhere without one", function()
		local first = Toast.new(root, {})
		local second = Toast.new(root, {})

		Toast.show("Here", "info")
		expect(visibleTexts(first.instance)).toEqual({})
		expect(visibleTexts(second.instance)).toEqual({ "Here" })

		second.destroy()
		first.destroy()
		Toast.show("Nowhere", "info")
		expect(#root:GetChildren()).toBe(0)
	end)
end)
