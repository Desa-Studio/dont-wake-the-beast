--!strict
-- Tests for what the banner says of the night peddler (spec 009, K): once, as he comes, after the night that
-- falls; and nothing to a new player on their first trip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local NightConfig = require(ReplicatedStorage.Shared.Config.Night)
local Config = require(ReplicatedStorage.Shared.Config.Peddler)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local HERE = "Snoozy Sam is here! See what he sells!"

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
	Steps.push(harness, { pen = {} })
	ClientHarness.check(harness)
end)

afterEach(function()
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

-- Lets the night that he comes with fall, and its own news pass.
local function letHimCome()
	local fallsAt = PeddlerScene.moment(harness).opensAt - Config.ComeSeconds
	PeddlerScene.goTo(harness, fallsAt - 0.1)
	PeddlerScene.goTo(harness, fallsAt)
	ClientHarness.advance(harness, NightConfig.NewsSeconds + 0.1)
end

describe("Announcement of the night peddler", function()
	it("says that he is here once the night was told, and it leaves", function()
		letHimCome()
		expect(shown()).toBe(HERE)
		ClientHarness.advance(harness, NightConfig.NewsSeconds + 0.1)
		expect(Stage.waitFor(function()
			return shown() == nil
		end)).toBe(true)
	end)

	it("says nothing of him while he is switched off", function()
		Steps.push(harness, { switchedOff = { Sam = true } })
		letHimCome()
		expect(shown()).never.toBe(HERE)
	end)

	it("says nothing to a new player on their first trip", function()
		Steps.push(harness, { tutorial = { step = 1, goal = "capture" } })
		letHimCome()
		expect(shown()).toBeNil()
	end)
end)
