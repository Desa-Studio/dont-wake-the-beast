--!strict
-- Tests for the vibration in SettingsControls (spec 013): it changes at once, reaches the server alone and is on
-- for who never chose.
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
local ctx: ClientContext.ClientContext
local settings: ClientContext.SettingsControlsController

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	settings = ctx.SettingsControls
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

-- The server says what the player has saved; nil for who never chose.
local function arrive(vibration: boolean?)
	local listener = assert(harness.stateListener, "expected ClientState to listen")
	local saved = {
		sound = true,
		music = true,
		effects = "Auto",
		pajamas = true,
		vibration = vibration,
	}
	listener({ values = { settings = saved }, cleared = {} })
end

-- What each request for the settings carried, in order.
local function sent(): { unknown }
	local all = {}
	for _, request in harness.sent do
		if request.name == "SetSettings" then
			table.insert(all, request.args)
		end
	end
	return all
end

describe("SettingsControls and the vibration", function()
	it("turns it off at once and tells the server that alone", function()
		arrive(nil)
		local set = jest.spyOn(ctx.Effects, "setVibration")

		settings.setVibration(false)

		expect(set).toHaveBeenLastCalledWith(false)
		expect(settings.get().vibration).toBe(false)
		expect(sent()).toEqual({ { vibration = false } })
	end)

	it("has the player feel it when they turn it on, and not when they turn it off", function()
		arrive(nil)
		local vibrate = jest.spyOn(ctx.Effects, "vibrate")

		settings.setVibration(false)
		expect(vibrate).never.toHaveBeenCalled()
		settings.setVibration(true)

		expect(vibrate).toHaveBeenCalledTimes(1)
	end)

	it("takes what the server has saved, and on for who never chose", function()
		local set = jest.spyOn(ctx.Effects, "setVibration")
		arrive(nil)
		expect(set).toHaveBeenLastCalledWith(true)

		arrive(false)

		expect(set).toHaveBeenLastCalledWith(false)
	end)
end)
