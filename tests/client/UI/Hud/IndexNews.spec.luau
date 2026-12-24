--!strict
-- Tests for IndexNews: the red mark of the index says there is something new in the collection until
-- the player opens it, or a reward to collect, and shows on More on a phone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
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
	screen = require(UI.Hud.PanelButtons).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- Sends a collection with the first `count` species of Meadow and the rewards of `claimed`.
local function collect(count: number, claimed: { [string]: boolean }?)
	local CollectionRules = require(ReplicatedStorage.Shared.Rules.CollectionRules)
	local obtained = {}
	for index, species in CollectionRules.speciesOf("Meadow") do
		if index <= count then
			obtained[species.id] = { Normal = true }
		end
	end
	Steps.push(harness, { collection = { obtained = obtained, claimed = claimed or {} } })
end

local function isMarked(button: string): boolean
	local found = screen.instance:FindFirstChild(button, true)
	local mark = found and found:FindFirstChild("Mark")
	assert(mark and mark:IsA("GuiObject"), "expected the mark of the button")
	return mark.Visible
end

describe("IndexNews", function()
	it("marks what is new until the index is opened, and not what the player had", function()
		expect(isMarked("IndexButton")).toBe(false)
		collect(1)
		expect(isMarked("IndexButton")).toBe(false)

		collect(2)
		expect(isMarked("IndexButton")).toBe(true)
		expect(isMarked("MoreButton")).toBe(false)

		ctx.PanelControls.open("Index")
		expect(isMarked("IndexButton")).toBe(false)
		ctx.PanelControls.close()
		expect(isMarked("IndexButton")).toBe(false)
	end)

	it("marks the coins of a new species until they are collected", function()
		collect(1)
		Steps.push(harness, { collectionDue = { meadow_common = { Normal = true } } })
		ctx.PanelControls.open("Index")
		ctx.PanelControls.close()
		expect(isMarked("IndexButton")).toBe(true)

		Steps.push(harness, { collectionDue = {} })
		expect(isMarked("IndexButton")).toBe(false)
	end)

	it("marks a reward until it is collected", function()
		collect(4)
		expect(isMarked("IndexButton")).toBe(true)

		ctx.PanelControls.open("Index")
		ctx.PanelControls.close()
		expect(isMarked("IndexButton")).toBe(true)

		collect(4, { Meadow = true })
		expect(isMarked("IndexButton")).toBe(false)
	end)
end)
