--!strict
-- Tests for what the Golden Hour looks like (spec 012, AS): a sign in the plaza that counts down to it from the day
-- before, and a golden light and lanterns in the sky all through it; nothing of it with it switched off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Looks = require(ReplicatedStorage.Shared.Config.GoldenHourLooks)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local HourSteps = require(ReplicatedStorage.Tests.client.GoldenHourSteps)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local HOUR = Config.LastsSeconds

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	harness.ownPosition = Steps.home
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function views(): Instance
	return assert(harness.viewRoot:FindFirstChild("NightViews"), "expected the views of the night")
end

local function sign(): Instance?
	return views():FindFirstChild("GoldenHourSign")
end

local function bodies(): { BasePart }
	local found = {}
	for _, item in views():GetDescendants() do
		if item:IsA("BasePart") and item.Name == "LanternBody" then
			table.insert(found, item)
		end
	end
	return found
end

describe("The sign of the Golden Hour", function()
	it("is not there while it is switched off, nor until the day before", function()
		HourSteps.goTo(harness, -3600)
		expect(sign()).toBeNil()
		HourSteps.switch(harness, true)
		expect(sign()).never.toBeNil()
		HourSteps.switch(harness, false)
		expect(sign()).toBeNil()

		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, HOUR + 60)
		expect(sign()).toBeNil()
	end)

	it("counts down to its start and then to its end", function()
		HourSteps.switch(harness, true)
		for _, step in
			{
				{ at = -5 * 3600 - 12 * 60, name = "Starts in", change = "5h 12m" },
				{ at = -125, name = "Starts in", change = "2:05" },
				{ at = HOUR - 125, name = "Ends in", change = "2:05" },
			}
		do
			HourSteps.goTo(harness, step.at)
			local board = assert(sign(), "expected the sign")
			expect({ step.at, Probe.shows(board, step.name), Probe.shows(board, step.change) }).toEqual({
				step.at,
				true,
				true,
			})
		end
	end)
end)

describe("The sky of the Golden Hour", function()
	it(
		"fills with lanterns round the player, which bump into nobody, and empties as it ends",
		function()
			HourSteps.switch(harness, true)
			HourSteps.goTo(harness, -1)
			expect(#bodies()).toBe(0)
			HourSteps.goTo(harness, 0)
			HourSteps.run(harness, Looks.FadeSeconds + 0.1)
			local lanterns = bodies()
			expect(#lanterns).toBe(Looks.Lanterns.Count)
			for _, body in lanterns do
				local away = body.Position - Steps.home
				expect(math.max(math.abs(away.X), math.abs(away.Z)) <= Looks.Lanterns.Span / 2 + 1).toBe(
					true
				)
				expect(body.CanCollide or body.CanTouch or body.CanQuery or body.CastShadow).toBe(
					false
				)
				expect(body.Transparency).toBeCloseTo(0)
			end

			HourSteps.goTo(harness, HOUR)
			HourSteps.run(harness, Looks.FadeSeconds + 0.2)
			expect(#bodies()).toBe(0)
		end
	)
end)

describe("The lanterns of the Golden Hour", function()
	it("are already there round who walks far", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 100)
		HourSteps.run(harness, Looks.FadeSeconds + 0.1)
		harness.ownPosition = Steps.home + Vector3.new(0, 0, -900)
		HourSteps.run(harness, 0.1)
		for _, body in bodies() do
			expect(math.abs(body.Position.Z - Steps.home.Z + 900) <= Looks.Lanterns.Span / 2 + 1).toBe(
				true
			)
		end
	end)

	it("are not there in Low, where the sign stays", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 100)
		HourSteps.run(harness, Looks.FadeSeconds + 0.1)
		ctx.NightView.setDetail("Low")
		HourSteps.run(harness, 0.1)
		expect(#bodies()).toBe(0)
		expect(sign()).never.toBeNil()
	end)
end)
