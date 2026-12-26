--!strict
-- Tests for what the Golden Hour looks like (spec 012, AS): a sign in the plaza that counts down to it from the day
-- before, and a golden light and lanterns in the sky all through it; nothing of it with it switched off.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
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
	jest.restoreAllMocks()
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

	it("is not there for who still learns the game", function()
		Steps.push(harness, { tutorial = { step = 1, goal = "capture" } })
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 60)
		expect(sign()).toBeNil()
	end)
end)

describe("What the sign of the Golden Hour says", function()
	it("is large, stands on the ground and says what the hour brings", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, -3600)
		local board = assert(sign(), "expected the sign") :: Model
		local at, size = board:GetBoundingBox()
		expect(size.Y).toBeGreaterThan(12)
		expect(at.Position.Y - size.Y / 2).toBeCloseTo(0, 0)
		expect(math.abs(at.Position.X - Config.Sign.X)).toBeLessThan(1)
		expect(Probe.shows(board, `{Config.Factor}x mutants`)).toBe(true)
		-- What is written fills the panel as on the sign of any stand.
		local gui = board:FindFirstChild("Sign", true) :: SurfaceGui
		local panel = gui.Parent :: BasePart
		expect(gui.PixelsPerStud * panel.Size.X).toBeCloseTo(50 * 4.9, 0)
	end)

	it(
		"counts down to its start, with its day and hour for the player, and then to its end",
		function()
			local LocalTime = require(ReplicatedStorage.Shared.Infra.LocalTime)
			jest.spyOn(LocalTime, "of").mockReturnValue({ weekday = 1, hour = 0, minute = 30 })
			jest.spyOn(LocalTime, "locale").mockReturnValue("en-us")
			HourSteps.switch(harness, true)
			for _, step in
				{
					{ at = -5 * 3600 - 12 * 60, name = "Sunday, 12:30 AM", change = "5h 12m" },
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
		end
	)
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
			end

			HourSteps.goTo(harness, HOUR)
			HourSteps.run(harness, Looks.FadeSeconds + 0.2)
			expect(#bodies()).toBe(0)
		end
	)
end)

-- How high the lanterns are, one with another, and how much the first one shows.
local function height(): number
	local sum, lanterns = 0, bodies()
	for _, body in lanterns do
		sum += body.Position.Y
	end
	return sum / #lanterns
end

describe("The lanterns of the Golden Hour", function()
	it("come up from below and go up as they leave", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 0)
		HourSteps.run(harness, 0.5)
		local first = height()
		HourSteps.run(harness, Looks.FadeSeconds)
		local there = height()
		expect(there - first).toBeGreaterThan(Looks.Lanterns.Rise / 3)

		HourSteps.goTo(harness, HOUR)
		HourSteps.run(harness, Looks.FadeSeconds - 0.5)
		expect(height() - there).toBeGreaterThan(Looks.Lanterns.Rise / 3)
	end)

	it("keep still for who wants less motion", function()
		local CameraShot = require(ReplicatedStorage.Shared.Infra.CameraShot)
		local spy = jest.spyOn(CameraShot, "isStill")
		spy.mockReturnValue(true)
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 0)
		HourSteps.run(harness, 0.5)
		local before = {}
		for index, body in bodies() do
			before[index] = body.Position
		end
		HourSteps.run(harness, 3)
		for index, body in bodies() do
			expect((body.Position - before[index]).Magnitude).toBeCloseTo(0)
		end
		spy.mockRestore()
	end)
end)

describe("The lanterns round a player", function()
	it("are there already for who comes in the middle of it, as the cover goes", function()
		local FirstCover = require(ReplicatedFirst.First.FirstCover)
		jest.spyOn(FirstCover, "current").mockReturnValue({})
		HourSteps.goTo(harness, 600)
		HourSteps.switch(harness, true)
		HourSteps.run(harness, 0.1)
		local clearest = 1
		for _, body in bodies() do
			clearest = math.min(clearest, body.Transparency)
		end
		expect(clearest).toBe(0)
	end)

	it("are gone by the time they jump to the other side", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 100)
		HourSteps.run(harness, Looks.FadeSeconds + 0.1)
		for step = 1, 40 do
			local here = Steps.home + Vector3.new(0, 0, -5 * step)
			harness.ownPosition = here
			HourSteps.run(harness, 0.1)
			for _, body in bodies() do
				local away = body.Position - here
				local edge = Looks.Lanterns.Span / 2 - math.max(math.abs(away.X), math.abs(away.Z))
				if edge < 2 then
					expect(body.Transparency).toBeGreaterThan(0.85)
				end
			end
		end
	end)
end)

describe("The lanterns of who walks far or wants few effects", function()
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

describe("The sign of the Golden Hour between the camera and the player", function()
	it(
		"lets them be seen from behind it, as large as it is, and is whole from the front",
		function()
			HourSteps.switch(harness, true)
			HourSteps.goTo(harness, -3600)
			local made = assert(sign(), "expected the sign")
			local board = made:FindFirstChild("Board") :: BasePart
			-- It looks at the plots, towards the larger z.
			local foot = Vector3.new(Config.Sign.X, 0, Config.Sign.Y)
			harness.ownPosition = foot + Vector3.new(0, 3, 8)
			for _, case in { { back = -12, isSeen = true }, { back = 20, isSeen = false } } do
				harness.here = foot + Vector3.new(0, 14, case.back)
				for _ = 1, 10 do
					ClientHarness.advance(harness, 0.1)
				end
				expect(board.LocalTransparencyModifier > 0.5).toBe(case.isSeen)
				expect((made:FindFirstChild("Sign", true) :: SurfaceGui).Enabled).toBe(
					not case.isSeen
				)
			end
		end
	)
end)
