--!strict
-- Tests for Switch: what the player sees and causes with an On/Off switch: its knob slides, its word
-- changes and whoever listens hears of it once.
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

local Switch: typeof(require(UI.Primitives.Switch))
local root: ScreenGui
local calls: { boolean }

local function newSwitch(on: boolean)
	return Switch.new(root, {
		on = on,
		onChanged = function(isOn: boolean)
			table.insert(calls, isOn)
		end,
	})
end

local function piece(instance: Instance, name: string): GuiObject
	local found = instance:FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected a piece named {name}`)
	return found
end

-- How far right the middle of the knob is, from 0 to 1 of the switch.
local function knobAt(instance: GuiObject): number
	local knob = piece(instance, "Knob")
	local middle = knob.AbsolutePosition.X + knob.AbsoluteSize.X / 2
	return (middle - instance.AbsolutePosition.X) / instance.AbsoluteSize.X
end

-- The word the player reads on it.
local function word(instance: Instance): string
	local on, off = piece(instance, "On"), piece(instance, "Off")
	expect(on.Visible).never.toBe(off.Visible)
	return if on.Visible then (on :: TextLabel).Text else (off :: TextLabel).Text
end

beforeEach(function()
	jest.resetModules()
	Switch = require(UI.Primitives.Switch)
	root = Stage.mount()
	calls = {}
end)

afterEach(function()
	root:Destroy()
end)

describe("Switch", function()
	it("moves its knob and calls once", function()
		local switch = newSwitch(false)
		task.wait()
		expect(knobAt(switch.instance)).toBeLessThan(0.4)
		expect(word(switch.instance)).toBe("Off")

		switch.activate()

		expect(calls).toEqual({ true })
		expect(word(switch.instance)).toBe("On")
		expect(Stage.waitFor(function()
			return knobAt(switch.instance) > 0.6
		end)).toBe(true)
		switch.activate()
		expect(calls).toEqual({ true, false })
		expect(Stage.waitFor(function()
			return knobAt(switch.instance) < 0.4
		end)).toBe(true)
	end)

	it("follows what it is told without calling", function()
		local switch = newSwitch(false)

		switch.setOn(true)
		switch.setOn(true)

		expect(calls).toEqual({})
		expect(word(switch.instance)).toBe("On")
		switch.activate()
		expect(calls).toEqual({ false })
	end)

	it("never puts its word under its knob", function()
		for _, on in { true, false } do
			local switch = newSwitch(on)
			task.wait()
			local shown = piece(switch.instance, if on then "On" else "Off")
			expect(Stage.covers(piece(switch.instance, "Knob"), shown)).toBe(false)
			switch.destroy()
		end
	end)
end)

describe("Switch states", function()
	it("has hover, press and focus", function()
		local switch = newSwitch(true)
		local scale = switch.instance:FindFirstChild("Scale", true)
		assert(scale and scale:IsA("UIScale"), "expected a UIScale named Scale")
		local function read(): number
			return scale.Scale
		end

		switch.hover(true)
		expect(Stage.settle(read, Theme.Motion.HoverScale)).toBeCloseTo(Theme.Motion.HoverScale, 3)
		switch.press()
		expect(Stage.settle(read, Theme.Motion.PressScale)).toBeCloseTo(Theme.Motion.PressScale, 3)
		switch.release()
		switch.hover(false)
		expect(Stage.settle(read, 1)).toBeCloseTo(1, 3)

		expect(switch.instance.Selectable).toBe(true)
		expect(switch.instance.SelectionImageObject).toBeDefined()
		-- A finger hits it on the smallest phone too.
		local smallest = Theme.Sizes.MinScale
		expect(switch.instance.AbsoluteSize.X * smallest).toBeGreaterThanOrEqual(44)
		expect(switch.instance.AbsoluteSize.Y * smallest).toBeGreaterThanOrEqual(44)
	end)

	it("leaves nothing behind when it is destroyed", function()
		local switch = newSwitch(true)
		local ring = assert(switch.instance.SelectionImageObject, "expected a focus ring")

		switch.destroy()

		expect(#root:GetChildren()).toBe(0)
		local accepted = pcall(function()
			ring.Parent = root
		end)
		expect(accepted).toBe(false)
	end)
end)

-- Longer than the slide of the knob and the flash.
local SETTLED = 0.6

-- Where the knob ends, and whether the flash over the track is gone, once everything has settled.
local function rest(switch: { read instance: GuiObject }): { [string]: unknown }
	Stage.playOut(SETTLED)
	return {
		isRight = knobAt(switch.instance) > 0.6,
		word = word(switch.instance),
		flash = piece(switch.instance, "Flash").BackgroundTransparency,
	}
end

-- Until the knob is on its way.
local function halfway(switch: { read instance: GuiObject })
	Stage.startsToMove(function(): number
		return knobAt(switch.instance)
	end)
end

describe("A switch pressed several times in one frame", function()
	for _, starts in { false, true } do
		for presses = 2, 4 do
			it(
				`ends as its word says from {starts} with {presses} presses while it slides`,
				function()
					local switch = newSwitch(starts)
					task.wait()
					switch.activate()
					halfway(switch)
					for _ = 1, presses do
						switch.activate()
					end
					local isOn = calls[#calls]
					expect(#calls).toBe(presses + 1)
					expect(rest(switch)).toEqual({
						isRight = isOn,
						word = if isOn then "On" else "Off",
						flash = 1,
					})
				end
			)

			it(`ends as its word says from {starts} with {presses} presses at rest`, function()
				local switch = newSwitch(starts)
				task.wait()
				for _ = 1, presses do
					switch.activate()
				end
				local isOn = calls[#calls]
				expect(rest(switch)).toEqual({
					isRight = isOn,
					word = if isOn then "On" else "Off",
					flash = 1,
				})
			end)
		end
	end
end)
