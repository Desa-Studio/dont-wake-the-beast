--!strict
-- Tests for the contracts of the sprint 4 controllers (R001-T046): ProgressControls and
-- TreadmillView boot with the others. What they do is tested by the tasks that fill them.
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

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

describe("ProgressControls and TreadmillView contracts", function()
	it("boots ProgressControls and TreadmillView with the other controllers", function()
		expect(ctx.ProgressControls.name).toBe("ProgressControls")
		expect(ctx.TreadmillView.name).toBe("TreadmillView")
	end)

	it("hands out the signals of the progress", function()
		local progress = ctx.ProgressControls
		for _, signal in
			{
				progress.SpeedChanged,
				progress.TrainingChanged,
				progress.RebirthsChanged,
				progress.DrinkChanged,
				progress.Refused,
			} :: { any }
		do
			expect(type(signal.Connect)).toBe("function")
		end
	end)
end)
