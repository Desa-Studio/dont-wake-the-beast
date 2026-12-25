--!strict
-- Tests for the button of each card of the pen that has its beast follow the player (spec 007, M1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Config = require(ReplicatedStorage.Shared.Config.Companions)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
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
local TEXTS = Copy.Companions
local BUTTON = "FollowButton"
local PEN = {
	{ species = "meadow_epic" },
	{ species = "meadow_common", mutation = "Golden" },
	{ species = "meadow_epic" },
}

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local watch: Probe.Watch
local me: Instance

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	me = Instance.new("Folder")
	me.Parent = harness.serverRoot
	me:SetAttribute(Config.Attributes.Key, "meadow_epic")
	harness.players[harness.userId] = me
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

local function card(name: string): Instance
	return assert(screen.instance:FindFirstChild(name, true), `expected {name}`)
end

local function texts(): { string }
	local found = {}
	for index in PEN do
		table.insert(found, Probe.buttonText(card(`Beast{index}`), BUTTON))
	end
	return found
end

describe("The button to be followed", function()
	beforeEach(function()
		screen = require(UI.Panels.PenPanel).build(stage, ctx)
		ctx.PanelControls.open("Pen")
		push({ pen = PEN, penCapacity = 10 })
	end)

	it("says on every card like the one that follows that it does", function()
		-- Any of those alike may be the one: none of them has a button that does nothing.
		expect(texts()).toEqual({ TEXTS.Following, TEXTS.Follow, TEXTS.Following })
	end)

	it("asks for its beast, waits and says it once it follows", function()
		harness.answers.SetCompanion = function(): unknown
			task.wait()
			return { ok = true, value = true }
		end

		Probe.handlers(watch, card("Beast2"), BUTTON).activate(nil)
		expect(harness.sent[1].args).toEqual({ species = "meadow_common", mutation = "Golden" })
		expect(texts()[2]).toBe(TEXTS.Waiting)
		me:SetAttribute(Config.Attributes.Key, "meadow_common:Golden")
		task.wait()
		task.wait()

		expect(texts()).toEqual({ TEXTS.Follow, TEXTS.Following, TEXTS.Follow })
	end)

	it("shakes nothing and sells nothing: the sale goes on by itself", function()
		Probe.handlers(watch, card("Beast2"), BUTTON).activate(nil)
		task.wait()

		expect(ClientHarness.sentNames(harness)).toEqual({ "SetCompanion" })
		expect(Probe.buttonText(card("Beast2"), "SellButton")).never.toBe("")
	end)

	it("leaves the focus of a new window on the sale", function()
		local sell = card("Beast1"):FindFirstChild("SellButton", true) :: GuiButton
		local follow = card("Beast1"):FindFirstChild(BUTTON, true) :: GuiButton

		expect(sell.SelectionOrder).toBeLessThan(follow.SelectionOrder)
		expect(sell.NextSelectionUp).toBe(follow)
		expect(follow.NextSelectionDown).toBe(sell)
	end)
end)

describe("The window of a full pen", function()
	it("has no such button: there one only sells", function()
		screen = require(UI.Panels.FullPenPrompt).build(stage, ctx)
		push({ pen = PEN, penCapacity = 3, fullPen = { species = "meadow_rare" } })
		ctx.PanelControls.open("FullPen")

		expect(card("Choice1"):FindFirstChild(BUTTON, true)).toBeNil()
	end)
end)
