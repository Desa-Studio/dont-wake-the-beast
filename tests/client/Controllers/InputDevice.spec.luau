--!strict
-- Tests for Input and the device in use: the hint of each action, what a change of device or a window
-- that loses the focus lets go of, the actions of the interface and the keys nobody shares.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Config = require(ReplicatedStorage.Shared.Config.Input)
local Lifecycle = require(ReplicatedStorage.Shared.Infra.Lifecycle)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local FakeClock = require(ReplicatedStorage.Tests.fakes.FakeClock)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local GAMEPAD = Enum.PreferredInput.Gamepad
local KEYBOARD = Enum.PreferredInput.KeyboardAndMouse
local TOUCH = Enum.PreferredInput.Touch

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("Input.hintFor", function()
	it("shows the key of the device in use", function()
		expect(ctx.Input.hintFor("Capture")).toEqual({ text = "E" })

		ClientHarness.setPreferredInput(harness, GAMEPAD)
		expect(ctx.Input.hintFor("Capture")).toEqual({ text = "X", image = "ButtonX" })

		ClientHarness.setPreferredInput(harness, TOUCH)
		expect(ctx.Input.hintFor("Capture")).toBeNil()
	end)

	it("changes the hints with the device", function()
		local seen: { string } = {}
		ctx.Input.DeviceChanged:Connect(function(device: ClientContext.Device)
			local hint = ctx.Input.hintFor("Back")
			table.insert(seen, `{device} {if hint then hint.text else "nothing"}`)
		end)

		ClientHarness.setPreferredInput(harness, GAMEPAD)
		-- The engine may say it again: nothing changed.
		ClientHarness.setPreferredInput(harness, GAMEPAD)
		ClientHarness.setPreferredInput(harness, TOUCH)
		ClientHarness.setPreferredInput(harness, KEYBOARD)

		expect(seen).toEqual({ "Gamepad B", "Touch nothing", "Keyboard X" })
		expect(ctx.Input.device()).toBe("Keyboard")
	end)

	it("says nothing of an action the device has no key for", function()
		expect(ctx.Input.hintFor("More")).toBeNil()
		expect(ctx.Input.hintFor("Sprint")).toEqual({ text = "Shift" })

		ClientHarness.setPreferredInput(harness, GAMEPAD)

		expect(ctx.Input.hintFor("Menu")).toEqual({ text = "DPadUp", image = "DPadUp" })
		expect(ctx.Input.hintFor("Pen")).toBeNil()
	end)
end)

describe("Input held down", function()
	-- Holds the engine's Sprint down the way a key does. Returns every action that ended since.
	local function holdSprint(): { string }
		local ended: { string } = {}
		ctx.Input.ActionEnded:Connect(function(action: ClientContext.GameAction)
			table.insert(ended, action)
		end)
		local action = assert(harness.inputOwner:FindFirstChild("Sprint", true), "no Sprint")
		local key = Instance.new("InputBinding")
		key.Type = Enum.InputBindingType.Scriptable
		key.Parent = action
		key:Fire(true)
		task.wait()
		expect(ctx.TripControls.sprinting()).toBe(true)
		return ended
	end

	it("lets go of Sprint when the device changes", function()
		local ended = holdSprint()

		ClientHarness.setPreferredInput(harness, GAMEPAD)

		expect(ended).toEqual({ "Sprint" })
		expect(ctx.TripControls.sprinting()).toBe(false)
	end)

	it("lets go of Sprint when the window loses the focus", function()
		local ended = holdSprint()

		ClientHarness.blur(harness)

		expect(ended).toEqual({ "Sprint" })
		expect(ctx.TripControls.sprinting()).toBe(false)
	end)
end)

describe("Input without the server's actions", function()
	it("warns once when the server's actions never arrive", function()
		jest.resetModules()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)
		local Input = require(StarterPlayer.StarterPlayerScripts.Client.Controllers.Input)
		local owner, frame, clock = Instance.new("Folder"), Signal.new(), FakeClock.new(50)
		Lifecycle.run({ Input }, {
			inputOwner = owner,
			frame = frame,
			clock = function()
				return clock:now()
			end,
		})

		clock:advance(Config.ArrivalSeconds - 0.1)
		frame:Fire(1 / 60)
		expect(#warn.mock.calls).toBe(0)
		for _ = 1, 3 do
			clock:advance(Config.ArrivalSeconds)
			frame:Fire(1 / 60)
		end

		expect(#warn.mock.calls).toBe(1)
		owner:Destroy()
	end)

	it("says nothing when they are there", function()
		local Log = require(ReplicatedStorage.Shared.Infra.Log)
		local warn = jest.spyOn(Log, "warn").mockImplementation(function() end)

		ClientHarness.advance(harness, 2 * Config.ArrivalSeconds)

		expect(#warn.mock.calls).toBe(0)
	end)
end)

describe("Input keys", function()
	it("never binds one key to two actions that live together", function()
		local taken: { [Enum.KeyCode]: string } = {}
		local clashes: { string } = {}
		local count = 0
		for _, rows in { Config.Actions :: { any }, Config.Interface :: { any } } do
			for _, row in rows do
				for _, key: Enum.KeyCode in row.Binding do
					count += 1
					if taken[key] then
						table.insert(clashes, `{key.Name}: {taken[key]} and {row.Name}`)
					end
					taken[key] = row.Name
				end
			end
		end

		expect(clashes).toEqual({})
		-- Four actions of the game, Back and Menu with two each, the cart, the drink and eight numbers.
		expect(count).toBe(22)
	end)
end)

describe("Input of the interface", function()
	-- Every action of the interface that began since.
	local function listen(): { string }
		local began: { string } = {}
		ctx.Input.InterfaceBegan:Connect(function(action: ClientContext.InterfaceAction)
			table.insert(began, action)
		end)
		return began
	end

	it("tells each press of the interface once and leaves the server's context alone", function()
		local began = listen()

		ClientHarness.press(harness, "Pen")
		ClientHarness.press(harness, "Menu")

		expect(began).toEqual({ "Pen", "Menu" })
		expect(harness.inputOwner:FindFirstChild("Pen", true)).toBeNil()
	end)

	it("has a Back only while there is something to go back from", function()
		local began = listen()
		ClientHarness.press(harness, "Back")
		ctx.Input.setBack("Panel", true)
		ctx.Input.setBack("Focus", true)
		ctx.Input.setBack("Panel", false)
		ClientHarness.press(harness, "Back")
		ctx.Input.setBack("Focus", false)
		ClientHarness.press(harness, "Back")

		expect(began).toEqual({ "Back" })
		local context = assert(harness.interfaceOwner:FindFirstChild("BackActions"), "no context")
		assert(context:IsA("InputContext"), "expected an InputContext")
		-- Over the game's own actions, and none of them hears it.
		expect(context.Priority).toBe(2000)
		expect(context.Sink).toBe(true)
	end)
end)
