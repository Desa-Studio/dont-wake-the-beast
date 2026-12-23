--!strict
-- Tests for the presses of the game: with Server Authority the engine plays the last steps again when the
-- server corrects them, and tells their presses again, also of a key that is already up. One tap is one press.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local Controllers = StarterPlayer.StarterPlayerScripts.Client.Controllers

describe("Input.Presses", function()
	local Presses: typeof(require(Controllers.Input.Presses))

	beforeEach(function()
		jest.resetModules()
		Presses = require(Controllers.Input.Presses)
	end)

	it("begins and ends once though it is told twice", function()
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

describe("Input and the steps the engine plays again", function()
	local harness: ClientHarness.Harness
	local ctx: ClientContext.ClientContext
	local key: InputBinding
	local heard: { string }

	beforeEach(function()
		jest.resetModules()
		harness = ClientHarness.new()
		ctx = ClientHarness.boot(harness)
		key = Instance.new("InputBinding")
		key.Type = Enum.InputBindingType.Scriptable
		key.Parent = assert(harness.inputOwner:FindFirstChild("Capture", true), "no Capture")
		heard = {}
		ctx.Input.ActionBegan:Connect(function(action: ClientContext.GameAction)
			table.insert(heard, `{action} down`)
		end)
		ctx.Input.ActionEnded:Connect(function(action: ClientContext.GameAction)
			table.insert(heard, `{action} up`)
		end)
	end)

	afterEach(function()
		ClientHarness.destroy(harness)
	end)

	-- Moves the key, now or in a step that the engine plays again.
	local function move(down: boolean, isReplay: boolean)
		harness.isResimulating = isReplay
		key:Fire(down)
		-- The engine delivers the change on the next resumption point.
		task.wait()
		harness.isResimulating = false
	end

	it("does not tell a tap again once the key is up", function()
		move(true, false)
		move(false, false)

		move(true, true)
		move(false, true)

		expect(heard).toEqual({ "Capture down", "Capture up" })
	end)

	it("does not end a held key, nor begin it again, for a step played again", function()
		move(true, false)

		move(false, true)
		move(true, true)
		expect(heard).toEqual({ "Capture down" })

		move(false, false)
		expect(heard).toEqual({ "Capture down", "Capture up" })
	end)

	it("tells two good taps in a row, with the first played again in between", function()
		move(true, false)
		move(false, false)
		move(true, true)
		move(false, true)
		move(true, false)
		move(false, false)

		expect(heard).toEqual({ "Capture down", "Capture up", "Capture down", "Capture up" })
	end)
end)
