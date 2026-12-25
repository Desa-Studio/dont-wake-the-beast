--!strict
-- Tests for the Dream Bed in the window of the pen (spec 010, P): the button that puts a beast in it, and the
-- card of the one that sleeps.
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
local TEXTS = Copy.Dreams
local GROW, WAKE = "GrowButton", "WakeButton"
local PEN = {
	{ species = "meadow_common" },
	{ species = "meadow_common", size = "Large" },
	{ species = "meadow_legendary" },
	{ species = "meadow_epic", size = "Small" },
}
-- The same with the first one in the bed for a while still.
local DREAMING = table.clone(PEN)
DREAMING[1] = { species = "meadow_common", wakesAt = 0 } :: any
local LEFT = 7 * 3600 + 32 * 60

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

local function has(name: string, button: string): boolean
	return card(name):FindFirstChild(button, true) ~= nil
end

-- The pen with the first beast in the bed until LEFT from now.
local function pushDreaming()
	local serverTime = assert(ctx.deps.serverTime, "expected the clock of the server")
	local pen = table.clone(DREAMING)
	pen[1] = { species = "meadow_common", wakesAt = serverTime() + LEFT } :: any
	push({ pen = pen, penCapacity = 10 })
end

local function openPen()
	screen = require(UI.Panels.PenPanel).build(stage, ctx)
	ctx.PanelControls.open("Pen")
	push({ pen = PEN, penCapacity = 10 })
end

describe("The button that puts a beast in the Dream Bed", function()
	beforeEach(openPen)

	it("is on the cards of those that would grow, and on no other", function()
		local found = {}
		for index in PEN do
			table.insert(found, has(`Beast{index}`, GROW))
		end
		expect(found).toEqual({ true, false, false, true })
		expect(has("Beast2", "FollowButton")).toBe(true)
	end)

	it("asks for its beast, waits, and the card says how long is left", function()
		harness.answers.DreamBed = function(): unknown
			task.wait()
			return { ok = true, value = true }
		end

		Probe.handlers(watch, card("Beast1"), GROW).activate(nil)
		expect(harness.sent[1].args).toEqual({ index = 1, species = "meadow_common", on = true })
		expect(Probe.buttonText(card("Beast1"), GROW)).toBe(TEXTS.Going)
		pushDreaming()

		expect(Probe.shows(card("Beast1"), "7h 32m")).toBe(true)
		expect(has("Beast1", "SellButton")).toBe(false)
		expect(has("Beast1", "FollowButton")).toBe(false)
		expect(has("Beast4", GROW)).toBe(true)
	end)
end)

describe("The card of the beast that sleeps", function()
	beforeEach(function()
		openPen()
		pushDreaming()
	end)

	it("wakes it up before its time only with two presses", function()
		local clock = harness.clock
		Probe.handlers(watch, card("Beast1"), WAKE).activate(nil)
		expect(Probe.buttonText(card("Beast1"), WAKE)).toBe(TEXTS.Sure)
		expect(#harness.sent).toBe(0)
		clock:advance(1)
		Probe.handlers(watch, card("Beast1"), WAKE).activate(nil)

		expect(ClientHarness.sentNames(harness)).toEqual({ "DreamBed" })
		expect(harness.sent[1].args).toEqual({ index = 1, species = "meadow_common", on = false })
	end)

	it("counts down", function()
		harness.clock:advance(60)
		harness.frame:Fire(1)

		expect(Probe.shows(card("Beast1"), "7h 31m")).toBe(true)
	end)
end)

describe("The window of a full pen with one asleep", function()
	it("shows it sleeping, with nothing to press: it is not for sale", function()
		screen = require(UI.Panels.FullPenPrompt).build(stage, ctx)
		pushDreaming()
		push({ fullPen = { species = "meadow_rare" } })
		ctx.PanelControls.open("FullPen")

		expect(has("Choice1", "SellButton")).toBe(false)
		expect(has("Choice1", WAKE)).toBe(false)
		expect(Probe.shows(card("Choice1"), "7h 32m")).toBe(true)
		expect(has("Choice2", "SellButton")).toBe(true)
	end)
end)

describe("Two beasts alike, and one goes to bed", function()
	it("changes the card that was pressed, and leaves the other one as it was", function()
		screen = require(UI.Panels.PenPanel).build(stage, ctx)
		ctx.PanelControls.open("Pen")
		local common = { species = "meadow_common" }
		push({ pen = { common, common }, penCapacity = 10 })
		local pressed, other = card("Beast1"), card("Beast2")

		Probe.handlers(watch, pressed, GROW).activate(nil)
		push({ pen = { { species = "meadow_common", wakesAt = 9000 }, common } })

		expect(pressed.Parent).toBeNil()
		expect((card("Beast2"))).toBe(other)
	end)

	it(
		"takes the sale away from the one that went to bed, also in the window of a full pen",
		function()
			screen = require(UI.Panels.FullPenPrompt).build(stage, ctx)
			push({ pen = PEN, penCapacity = 4, fullPen = { species = "meadow_rare" } })
			ctx.PanelControls.open("FullPen")
			expect(has("Choice1", "SellButton")).toBe(true)

			pushDreaming()

			expect(has("Choice1", "SellButton")).toBe(false)
		end
	)
end)
