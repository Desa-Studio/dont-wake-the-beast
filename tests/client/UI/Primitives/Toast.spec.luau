--!strict
-- Tests for Toast: short messages that show one at a time and wait for their turn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Trove = require(ReplicatedStorage.Packages.Trove)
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
local FRAME = 1 / 60
local OUT_SECONDS = Theme.Motion.ToastOut.Time

local HURRIED = Theme.Motion.Toast.Hurried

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

-- Lets `seconds` go by for the toasts, frame by frame: they go by the clock and not by their tweens, so a test
-- that is about when they leave stops it with `jest.useFakeTimers` and moves it with this.
local function goBy(seconds: number)
	for _ = 0, math.ceil(seconds / FRAME) do
		jest.advanceTimersByTime(FRAME * 1000)
	end
end

beforeEach(function()
	jest.resetModules()
	Toast = require(UI.Primitives.Toast)
	root = Stage.mount()
end)

afterEach(function()
	jest.useRealTimers()
	root:Destroy()
end)

describe("Toast", function()
	it("shows a message on the stack", function()
		local toasts = Toast.new(root, {})
		expect(visibleTexts(toasts.instance)).toEqual({})

		Toast.show("Beast delivered", "good")

		expect(visibleTexts(toasts.instance)).toEqual({ "Beast delivered" })
	end)
end)

describe("Toast and those that wait", function()
	it("shows one at a time: the next one waits, and the one on screen leaves sooner", function()
		local toasts = Toast.new(root, { seconds = 60 })
		local before = #toasts.instance:GetDescendants()
		Toast.show("First", "info")
		Toast.show("Second", "good")
		expect(visibleTexts(toasts.instance)).toEqual({ "First" })

		local isNext = Stage.waitFor(function()
			return visibleTexts(toasts.instance)[1] == "Second"
		end)
		expect(isNext).toBe(true)
		expect(#visibleTexts(toasts.instance)).toBe(1)
		expect(#toasts.instance:GetDescendants()).toBe(before)
	end)

	it("lets what matters most stay all its time, whoever waits", function()
		jest.useFakeTimers()
		local toasts = Toast.new(root, { seconds = Theme.Motion.Toast.Hurried + 1 })
		Toast.show("First", "good", true)
		Toast.show("Second", "good")

		goBy(Theme.Motion.Toast.Hurried + 0.9)
		expect(visibleTexts(toasts.instance)).toEqual({ "First" })
		goBy(0.2 + OUT_SECONDS)
		expect(visibleTexts(toasts.instance)).toEqual({ "Second" })
	end)
end)

describe("Toast and too many", function()
	it("never forgets what matters most, though it waits the longest", function()
		local toasts = Toast.new(root, { seconds = 0.05 })
		Toast.show("On screen", "info")
		Toast.show("Bigger", "good", true)
		for index = 1, Theme.Sizes.Toast.Waiting do
			Toast.show(`Message {index}`, "info")
		end

		local isSaid = Stage.waitFor(function()
			return visibleTexts(toasts.instance)[1] == "Bigger"
		end)
		expect(isSaid).toBe(true)
	end)

	it("forgets the oldest of too many that wait", function()
		local toasts = Toast.new(root, { seconds = 0.05 })
		local most = Theme.Sizes.Toast.Waiting
		for index = 1, most + 2 do
			Toast.show(`Message {index}`, "info")
		end

		local seen: { [string]: boolean } = {}
		local isOver = Stage.waitFor(function()
			local text = visibleTexts(toasts.instance)[1]
			if text then
				seen[text] = true
			end
			return text == nil
		end)
		expect(isOver).toBe(true)
		-- The first one was on screen; the second was the oldest that waited.
		expect(seen["Message 1"]).toBe(true)
		expect(seen["Message 2"]).toBeNil()
		expect(seen[`Message {most + 2}`]).toBe(true)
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
		local toasts = Toast.new(root, { seconds = 0.1 })

		Toast.show("Not enough coins!", "bad")
		Toast.show("Got it!", "good")
		Toast.show("Not enough coins!", "bad")
		Toast.show("Got it!", "good")
		expect(visibleTexts(toasts.instance)).toEqual({ "Not enough coins!" })

		local texts: { string } = {}
		Stage.waitFor(function()
			local text = visibleTexts(toasts.instance)[1]
			if text and texts[#texts] ~= text then
				table.insert(texts, text)
			end
			return text == nil
		end)
		expect(texts).toEqual({ "Not enough coins!", "Got it!" })
	end)

	it("gives the one that is said again its whole time", function()
		jest.useFakeTimers()
		local toasts = Toast.new(root, { seconds = 3 })

		Toast.show("Again", "bad")
		goBy(2.9)
		Toast.show("Again", "bad")
		goBy(2.9)

		expect(visibleTexts(toasts.instance)).toEqual({ "Again" })
	end)
end)

describe("Toast while another leaves", function()
	it("comes in whole and leaves in its turn", function()
		-- The clock of the toasts stands still while their tweens, which are the ones of the engine, play.
		jest.useFakeTimers()
		local seconds = 1
		local toasts = Toast.new(root, { seconds = seconds })
		Toast.show("First", "bad")
		local scale = scaleOf(toasts.instance, "First")
		local function size(): number
			return scale.Scale
		end
		expect(Stage.settle(size, 1)).toBeCloseTo(1, 3)
		goBy(seconds)
		Stage.startsToMove(size)

		Toast.show("Second", "good")
		goBy(OUT_SECONDS)
		expect(visibleTexts(toasts.instance)).toEqual({ "Second" })
		expect(Stage.settle(size, 1)).toBeCloseTo(1, 3)

		goBy(seconds + OUT_SECONDS)
		expect(visibleTexts(toasts.instance)).toEqual({})
	end)

	it("does the same time after time", function()
		jest.useFakeTimers()
		local toasts = Toast.new(root, { seconds = 0.1 })
		for index = 1, 4 do
			Toast.show(`Message {index}`, "info")
			goBy(0.1 + OUT_SECONDS / 2)
		end

		-- Each of the four had its time by then.
		goBy(4 * (0.1 + OUT_SECONDS))
		expect(visibleTexts(toasts.instance)).toEqual({})
	end)
end)

describe("Toast and what shares its place", function()
	it("tells when the place is taken and when it is free", function()
		local trove = Trove.new()
		local told: { boolean } = {}
		Toast.follow(trove, function()
			table.insert(told, Toast.isShowing())
		end)
		local toasts = Toast.new(root, { seconds = 0.05 })
		Toast.show("One", "info")
		Toast.show("Two", "info")
		Stage.waitFor(function()
			return #visibleTexts(toasts.instance) == 0
		end)
		expect(told).toEqual({ true, false })

		trove:Destroy()
		Toast.show("Three", "info")
		toasts.destroy()
		expect(#told).toBe(2)
		expect(Toast.isShowing()).toBe(false)
	end)
end)

describe("Toast while something else has the word", function()
	it("is cut, and says nothing until it is let go", function()
		local toasts = Toast.new(root, { seconds = 60 })
		Toast.show("On screen", "good")
		Toast.hold(true)
		expect(visibleTexts(toasts.instance)).toEqual({})
		expect(Toast.isShowing()).toBe(false)

		Toast.show("Later", "good")
		task.wait(HURRIED + Theme.Motion.ToastOut.Time + 0.1)
		expect(visibleTexts(toasts.instance)).toEqual({})

		Toast.hold(false)
		expect(visibleTexts(toasts.instance)).toEqual({ "On screen" })
		expect(Stage.waitFor(function()
			return visibleTexts(toasts.instance)[1] == "Later"
		end, HURRIED + 1)).toBe(true)
	end)

	it("does not answer late a press that failed long ago", function()
		local toasts = Toast.new(root, { seconds = 60 })
		Toast.show("On screen", "bad")
		Toast.hold(true)
		Toast.show("Old", "bad")
		task.wait(HURRIED + 0.1)
		Toast.show("New", "bad")
		Toast.hold(false)
		expect(visibleTexts(toasts.instance)).toEqual({ "New" })
	end)

	it("does not say late what a press needed, either", function()
		local toasts = Toast.new(root, { seconds = 60 })
		Toast.hold(true)
		Toast.show("Hold it a little longer!", "tip")
		task.wait(HURRIED + 0.1)
		Toast.hold(false)
		expect(visibleTexts(toasts.instance)).toEqual({})
	end)

	it("does not say again what was there long enough to be read", function()
		local toasts = Toast.new(root, { seconds = 60 })
		Toast.show("Read", "good")
		task.wait(HURRIED + 0.1)
		Toast.hold(true)
		Toast.hold(false)
		expect(visibleTexts(toasts.instance)).toEqual({})
	end)
end)

describe("Toast and what waited for the word", function()
	it(
		"says after it what matters most, however long it waited and whatever failed since",
		function()
			local toasts = Toast.new(root, { seconds = 60 })
			Toast.show("Your cart broke!", "bad", true)
			Toast.hold(true)
			Toast.show("Got it!", "good")
			for index = 1, Theme.Sizes.Toast.Waiting + 1 do
				Toast.show(`Failed {index}`, "bad")
			end
			task.wait(HURRIED + 0.1)
			Toast.hold(false)
			expect(visibleTexts(toasts.instance)).toEqual({ "Your cart broke!" })

			toasts.show("Next", "info")
			Toast.hold(true)
			Toast.hold(false)
			expect(visibleTexts(toasts.instance)).toEqual({ "Your cart broke!" })
		end
	)

	it("keeps the good news, and of the presses that failed only the last", function()
		local toasts = Toast.new(root, { seconds = 0.05 })
		Toast.hold(true)
		Toast.show("Got it!", "good")
		for index = 1, Theme.Sizes.Toast.Waiting + 1 do
			Toast.show(`Failed {index}`, "bad")
		end
		Toast.hold(false)
		expect(visibleTexts(toasts.instance)).toEqual({ "Got it!" })
		local last = `Failed {Theme.Sizes.Toast.Waiting + 1}`
		expect(Stage.waitFor(function()
			return visibleTexts(toasts.instance)[1] == last
		end, 2)).toBe(true)
	end)
end)

describe("Toast lifetime", function()
	it("does nothing when a retained handle shows a message after destroy", function()
		local toasts = Toast.new(root, { seconds = 0.05 })
		local rows = toasts.instance:GetChildren()

		toasts.destroy()
		toasts.show("Late", "info")
		-- Time for it to show, which must not happen.
		Stage.pass(6)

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
