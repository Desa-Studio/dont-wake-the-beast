--!strict
-- Tests for SettingsControls and the focus of the window: the frames of a window that does not have it
-- say nothing of the device, so Auto does not count them (decision D98).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local settings: ClientContext.SettingsControlsController
-- Whether the window has the focus, as Roblox tells it: nil until it first does.
local focus: boolean?

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local ctx = ClientHarness.boot(harness)
	-- Reason: only these tests need a window, so the harness has none.
	local deps = ctx.deps :: any
	deps.isFocused = function(): boolean?
		return focus
	end
	settings = ctx.SettingsControls
	-- The server says that the player has Auto.
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	local values = { settings = { sound = true, music = true, effects = "Auto", pajamas = true } }
	listener({ values = values, cleared = {} })
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The game runs for `seconds` in frames of `frame` seconds.
local function run(seconds: number, frame: number)
	for _ = 1, math.round(seconds / frame) do
		harness.frame:Fire(frame)
	end
end

describe("SettingsControls and a window without the focus", function()
	beforeEach(function()
		focus = true
		run(16, 1 / 60)
	end)

	it("measures nothing while the window is not focused", function()
		focus = false
		run(10, 1 / 15)

		expect(settings.detail()).toBe("High")
	end)

	it("measures nothing in the first second back", function()
		run(5, 1 / 15)
		expect(settings.detail()).toBe("High")
		focus = false
		run(1, 1 / 15)
		focus = true

		run(0.9, 1 / 15)
		expect(settings.detail()).toBe("High")
		run(5, 1 / 15)
		expect(settings.detail()).toBe("Low")
	end)
end)

describe("SettingsControls before Roblox first tells of the focus", function()
	it("forgets what it measured in a window that did not have it", function()
		-- The player went to another window while the game loaded, and nothing told of that.
		focus = nil
		run(30, 1 / 15)
		expect(settings.detail()).toBe("Low")

		focus = true
		run(1, 1 / 60)
		expect(settings.detail()).toBe("High")
		run(30, 1 / 15)
		expect(settings.detail()).toBe("Low")
	end)

	it("does not start again on a phone, which runs no game behind another window", function()
		ClientHarness.destroy(harness)
		jest.resetModules()
		harness = ClientHarness.new()
		harness.preferredInput = Enum.PreferredInput.Touch
		local ctx = ClientHarness.boot(harness)
		-- Reason: only these tests need a window, so the harness has none.
		local deps = ctx.deps :: any
		deps.isFocused = function(): boolean?
			return focus
		end
		focus = nil
		expect(ctx.SettingsControls.detail()).toBe("Low")
		run(30, 1 / 60)
		expect(ctx.SettingsControls.detail()).toBe("High")

		focus = true
		run(1, 1 / 60)

		expect(ctx.SettingsControls.detail()).toBe("High")
	end)
end)
