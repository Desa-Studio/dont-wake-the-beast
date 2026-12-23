--!strict
-- Tests for Input/Presses: a press the engine tells twice, as Server Authority makes it do, begins once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)

local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers

local Presses: typeof(require(Controllers.Input.Presses))

beforeEach(function()
	jest.resetModules()
	Presses = require(Controllers.Input.Presses)
end)

describe("Input.Presses", function()
	it("begins and ends once though the engine tells it twice", function()
		expect(Presses.begin("Capture")).toBe(true)
		expect(Presses.begin("Capture")).toBe(false)
		expect(Presses.all()).toEqual({ "Capture" })

		expect(Presses.finish("Capture")).toBe(true)
		expect(Presses.finish("Capture")).toBe(false)
		expect(Presses.all()).toEqual({})

		expect(Presses.begin("Capture")).toBe(true)
	end)

	it("keeps each action apart", function()
		Presses.begin("Sprint")

		expect(Presses.begin("Calm")).toBe(true)
		expect(Presses.finish("Calm")).toBe(true)
		expect(Presses.all()).toEqual({ "Sprint" })
	end)
end)
