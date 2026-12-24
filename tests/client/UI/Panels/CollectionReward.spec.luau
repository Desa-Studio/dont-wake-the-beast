--!strict
-- Tests for the coins a new species leaves on its card of the collection panel (spec 007): the sign that
-- says how many, the tap that collects them and the tab that waits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local CollectionStage = require(ReplicatedStorage.Tests.client.UI.Panels.CollectionStage)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local harness: ClientHarness.Harness
local mounted: CollectionStage.Mounted

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	mounted = CollectionStage.mount(harness)
end)

afterEach(function()
	CollectionStage.destroy(mounted)
end)

local function owe(due: { [string]: { [string]: boolean } })
	Steps.push(harness, { collectionDue = due })
end

local function signOf(species: string): GuiObject
	return CollectionStage.find(mounted, "Find", CollectionStage.find(mounted, `{species}Card`))
end

describe("CollectionReward", function()
	it("shows the coins of a new species, and collects them with a tap", function()
		CollectionStage.push(mounted, 3)
		owe({ meadow_rare = { Normal = true } })
		harness.answers.ClaimSpeciesReward = function()
			return Result.ok(480)
		end
		local isSigned = Probe.shows(signOf("meadow_rare"), "+480")

		CollectionStage.press(mounted, "meadow_rareCard")

		expect({ isSigned, signOf("meadow_common").Visible }).toEqual({ true, false })
		expect(ClientHarness.sentNames(harness)).toEqual({ "ClaimSpeciesReward" })
		expect(signOf("meadow_rare").Visible).toBe(false)
		expect(Stage.waitFor(function()
			return mounted.screen.instance:FindFirstChild("Spark", true) ~= nil
		end)).toBe(true)
	end)

	it("asks for nothing while a claim waits", function()
		CollectionStage.push(mounted, 3)
		owe({ meadow_rare = { Normal = true } })
		harness.answers.ClaimSpeciesReward = function(): unknown
			return coroutine.yield()
		end

		CollectionStage.press(mounted, "meadow_rareCard")
		CollectionStage.press(mounted, "meadow_rareCard")

		expect(#ClientHarness.sentNames(harness)).toBe(1)
		expect(signOf("meadow_rare").Visible).toBe(true)
	end)

	it("opens on the tab with coins to collect", function()
		mounted.ctx.PanelControls.close()
		Stage.waitFor(function()
			return mounted.screen.instance:FindFirstChild("WaitingCard", true) == nil
		end)
		CollectionStage.push(mounted, 1)
		owe({ swamp_common = { Normal = true } })
		mounted.ctx.PanelControls.open("Index")

		expect(Stage.waitFor(function()
			return mounted.screen.instance:FindFirstChild("swamp_commonCard", true) ~= nil
		end)).toBe(true)
	end)
end)
