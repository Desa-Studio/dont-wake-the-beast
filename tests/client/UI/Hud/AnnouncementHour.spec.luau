--!strict
-- Tests for what the banner says of the Golden Hour (spec 012, AS): as it begins, once to who comes in the middle of
-- it and as it is over; and nothing to a new player on their first trip.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.GoldenHour)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local GoldenHourRules = require(ReplicatedStorage.Shared.Rules.GoldenHourRules)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local HourSteps = require(ReplicatedStorage.Tests.client.GoldenHourSteps)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.Announcement).build(stage, ctx)
end)

afterEach(function()
	jest.restoreAllMocks()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- What the banner says, or nil while it is hidden.
local function shown(): string?
	local root = screen.instance :: GuiObject
	local text = root:FindFirstChild("Text", true) :: TextLabel
	return if root.Visible then text.Text else nil
end

local function enter()
	Steps.push(harness, { pen = {} })
	-- The banner looks whether they are in and then what there is to tell, or the other way round.
	ClientHarness.check(harness)
	ClientHarness.check(harness)
end

describe("Announcement of the Golden Hour", function()
	it("says it instead of the night that begins it", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, -1)
		enter()
		expect(shown()).toBeNil()
		HourSteps.goTo(harness, 0)
		expect(shown()).toBe(Copy.GoldenHour.On)
	end)

	it("says it and not the Golden Moon too, when it looks before the night falls", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, -1)
		enter()
		harness.clock:advance(1)
		-- One frame long enough for every look: which of them goes first is not for the banner to know.
		harness.frame:Fire(0.25)
		ClientHarness.advance(harness, 0)
		expect(shown()).toBe(Copy.GoldenHour.On)
		ClientHarness.advance(harness, Config.NewsSeconds + 0.1)
		expect(shown()).never.toBe(Copy.Night.Golden)
	end)

	it("says it once to who comes in the middle of it", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 150)
		enter()
		expect(shown()).toBe(Copy.GoldenHour.On)
		ClientHarness.advance(harness, Config.NewsSeconds + 0.1)
		expect(Stage.waitFor(function()
			return shown() == nil
		end)).toBe(true)
		HourSteps.run(harness, 2)
		expect(shown()).toBeNil()
	end)
end)

describe("Announcement of the Golden Hour under the cover and as it ends", function()
	it("waits for the cover of the start to go", function()
		local FirstCover = require(ReplicatedFirst.First.FirstCover)
		local isCovered = jest.spyOn(FirstCover, "current")
		isCovered.mockReturnValue({})
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, 150)
		enter()
		expect(shown()).toBeNil()
		isCovered.mockReturnValue(nil)
		HourSteps.run(harness, 0.5)
		expect(shown()).toBe(Copy.GoldenHour.On)
	end)

	it("says that it is over after the night that ends it", function()
		local LocalTime = require(ReplicatedStorage.Shared.Infra.LocalTime)
		local asked = jest.spyOn(LocalTime, "of")
		asked.mockReturnValue({ weekday = 7, hour = 14, minute = 0 })
		jest.spyOn(LocalTime, "locale").mockReturnValue("es-co")
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, Config.LastsSeconds - 1)
		local next = GoldenHourRules.spanOf(harness.clock:now() + 1)
		enter()
		ClientHarness.advance(harness, 1)
		ClientHarness.advance(harness, 0)
		-- What it says to who has just come, and the night.
		ClientHarness.advance(harness, Config.NewsSeconds + 0.1)
		ClientHarness.advance(harness, NightConfig.NewsSeconds + 0.1)
		expect(shown()).toBe("Golden Hour over! Back Saturday, 2 PM!")
		-- That of the next one, a week from now.
		expect(asked).toHaveBeenLastCalledWith(next)
	end)
end)

describe("Announcement of a Golden Hour that is not", function()
	it("does not say that it comes back next week once it was switched off", function()
		HourSteps.switch(harness, true)
		HourSteps.goTo(harness, Config.LastsSeconds - 600)
		enter()
		ClientHarness.advance(harness, Config.NewsSeconds + 0.1)
		HourSteps.switch(harness, false)
		HourSteps.goTo(harness, Config.LastsSeconds)
		for _ = 1, 4 do
			expect(string.find(shown() or "", "over", 1, true)).toBeNil()
			ClientHarness.advance(harness, Config.NewsSeconds + 0.1)
		end
	end)

	it("says nothing of it switched off, nor to a new player", function()
		HourSteps.goTo(harness, 150)
		enter()
		expect(shown()).toBeNil()

		Steps.push(harness, { tutorial = { step = 1, goal = "capture" } })
		HourSteps.switch(harness, true)
		HourSteps.run(harness, 1)
		expect(shown()).toBeNil()
	end)
end)
