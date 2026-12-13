--!strict
-- Tests for Layers.wire: the engine events of a pressable piece reach its handlers. A script
-- cannot fire the events of a GuiButton, so the test catches the listener `wire` connects to
-- each signal and calls it the way the engine would.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Trove = require(ReplicatedStorage.Packages.Trove)

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local Layers = require(UI.Primitives.Layers)

-- Reason: a listener receives what the engine passes; the test hands it look-alike tables.
type Listener = (...any) -> ()

-- Wires a bare button and returns the listener connected to each signal, by signal name, and
-- the log the handlers write when a listener calls them.
local function wired(): ({ [string]: Listener }, { string })
	local log: { string } = {}
	local handlers: Layers.Handlers = {
		hover = function(over: boolean)
			table.insert(log, `hover {over}`)
		end,
		press = function()
			table.insert(log, "press")
		end,
		release = function()
			table.insert(log, "release")
		end,
		activate = function(inputType: Enum.UserInputType?)
			table.insert(log, `activate {inputType}`)
		end,
	}
	local trove = Trove.new()
	local connect = jest.spyOn(trove, "Connect")
	Layers.wire(Instance.new("ImageButton"), trove, handlers)
	local listeners: { [string]: Listener } = {}
	for _, call in connect.mock.calls do
		local name = string.match(tostring(call[2]), "(%w+)$")
		assert(name, `expected a signal, got {call[2]}`)
		listeners[name] = call[3]
	end
	trove:Destroy()
	return listeners, log
end

local function input(kind: Enum.UserInputType): { UserInputType: Enum.UserInputType }
	return { UserInputType = kind }
end

describe("Layers.wire", function()
	it("connects pointer, touch and focus events to hover, press and release", function()
		local listeners, log = wired()

		listeners.InputBegan(input(Enum.UserInputType.MouseMovement))
		listeners.MouseButton1Down(0, 0)
		listeners.MouseButton1Up(0, 0)
		listeners.InputEnded(input(Enum.UserInputType.MouseMovement))
		listeners.InputEnded(input(Enum.UserInputType.Touch))
		listeners.SelectionGained()
		listeners.SelectionLost()

		expect(log).toEqual({
			"hover true",
			"press",
			"release",
			"hover false",
			"release",
			"release",
			"hover true",
			"hover false",
			"release",
		})
	end)

	it("lets only a mouse hover: a finger never leaves a button grown", function()
		local listeners, log = wired()

		listeners.InputBegan(input(Enum.UserInputType.Touch))

		expect(log).toEqual({})
	end)

	it("tells the handler which kind of input activated the button", function()
		local listeners, log = wired()

		listeners.Activated(input(Enum.UserInputType.Gamepad1), 0)

		expect(log).toEqual({ "activate Enum.UserInputType.Gamepad1" })
	end)
end)
