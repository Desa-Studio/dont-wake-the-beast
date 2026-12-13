--!strict
-- Tests for FullPenPrompt: the choice of what to sell when a beast arrives at a full pen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local PEN = { { species = "meadow_common" }, { species = "meadow_rare" } }
local ARRIVING = table.freeze({ species = "meadow_uncommon" })

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screen = require(UI.Panels.FullPenPrompt).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown }, cleared: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = cleared or {} })
end

local function choice(index: number): Instance
	local found = screen.instance:FindFirstChild(`Choice{index}`, true)
	return assert(found, `expected the choice {index}`)
end

local function window(): GuiObject
	local found = screen.instance:FindFirstChild("Window", true)
	assert(found and found:IsA("GuiObject"), "expected the window of the prompt")
	return found
end

describe("FullPenPrompt", function()
	it("lists the arriving beast first and the pen after, each with its sell value", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		expect(Probe.shows(choice(0), "New")).toBe(true)
		expect(Probe.shows(choice(0), "Dandy Dozer")).toBe(true)
		expect(Probe.buttonText(choice(0), "SellButton")).toBe("Sell for 180")
		expect(Probe.shows(choice(1), "Meadow Snoozer")).toBe(true)
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sell for 60")
		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Sell for 480")
		expect(Probe.shows(choice(1), "New")).toBe(false)
	end)

	it("choosing one sends ResolveFullPen with its index, 0 for the arriving one", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		Probe.handlers(watch, choice(0), "SellButton").activate(nil)
		Probe.handlers(watch, choice(2), "SellButton").activate(nil)

		expect(ClientHarness.sentNames(harness)).toEqual({ "ResolveFullPen", "ResolveFullPen" })
		expect(harness.sent[1].args).toEqual({ index = 0, species = "meadow_uncommon" })
		expect(harness.sent[2].args).toEqual({ index = 2, species = "meadow_rare" })
	end)

	it("closes when fullPen is cleared", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })
		expect(window().Visible).toBe(true)

		pushState({}, { "fullPen" })

		expect(Stage.waitFor(function()
			return not window().Visible
		end)).toBe(true)
	end)
end)
