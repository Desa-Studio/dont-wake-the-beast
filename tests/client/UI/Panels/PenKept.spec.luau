--!strict
-- Tests for what the panels of the pen keep when it changes: a card or a row goes on with its beast to
-- its new place, and only what is new is built. Building all of them again took 40 ms for 30 beasts.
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
local COMMON, RARE = { species = "meadow_common" }, { species = "meadow_rare" }
local UNCOMMON = { species = "meadow_uncommon" }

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
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function pushState(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

local function piece(name: string): GuiObject
	local found = screen.instance:FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected {name}`)
	return found
end

local function press(within: Instance, name: string)
	Probe.handlers(watch, within, name).activate(nil)
end

describe("PenPanel when the pen changes", function()
	beforeEach(function()
		screen = require(UI.Panels.PenPanel).build(stage, ctx)
		ctx.PanelControls.open("Pen")
		pushState({ pen = { COMMON, RARE, UNCOMMON }, penCapacity = 10 })
	end)

	it("moves the cards of the beasts that stay, and builds none", function()
		local sold, second, third = piece("Beast1"), piece("Beast2"), piece("Beast3")
		pushState({ pen = { RARE, UNCOMMON } })

		expect(sold.Parent).toBeNil()
		expect(piece("Beast1")).toBe(second)
		expect(piece("Beast2")).toBe(third)
		expect(second.LayoutOrder).toBe(1)
		expect(third.LayoutOrder).toBe(2)
		expect(screen.instance:FindFirstChild("Beast3", true)).toBeNil()
	end)

	it("sells the beast of a card that moved, at its new place", function()
		pushState({ pen = { RARE, UNCOMMON } })
		press(piece("Beast2"), "SellButton")
		ClientHarness.advance(harness, 0.5)
		press(piece("Beast2"), "SellButton")

		expect(ClientHarness.sentNames(harness)).toEqual({ "SellBeast" })
		expect(harness.sent[1].args).toMatchObject({ index = 2 })
	end)
end)

describe("PenPanel when the beast sold leaves", function()
	local function sell(name: string)
		for _ = 1, 2 do
			press(piece(name), "SellButton")
			ClientHarness.advance(harness, 0.5)
		end
	end

	beforeEach(function()
		screen = require(UI.Panels.PenPanel).build(stage, ctx)
		ctx.PanelControls.open("Pen")
		pushState({ pen = { COMMON, RARE, COMMON, RARE }, penCapacity = 10 })
	end)

	it("takes away its card, and not the one of another beast like it", function()
		local first, sold, last = piece("Beast1"), piece("Beast2"), piece("Beast4")
		sell("Beast2")
		pushState({ pen = { COMMON, COMMON, RARE } })

		expect(sold.Parent).toBeNil()
		expect(piece("Beast1")).toBe(first)
		expect(piece("Beast3")).toBe(last)
		expect(Probe.buttonText(last, "SellButton")).toBe("Sell 480")
	end)

	it("gives the buttons back when the answer comes after the pen", function()
		local isAnswered = false
		harness.answers.SellBeast = function(): unknown
			while not isAnswered do
				task.wait()
			end
			return { ok = true }
		end
		sell("Beast2")
		pushState({ pen = { COMMON, COMMON, RARE } })
		local before = Probe.isEnabled(piece("Beast1"), "SellButton")
		isAnswered = true
		task.wait()
		task.wait()

		expect(before).toBe(false)
		expect(Probe.isEnabled(piece("Beast1"), "SellButton")).toBe(true)
	end)
end)

describe("FullPenPrompt when the pen changes", function()
	beforeEach(function()
		screen = require(UI.Panels.FullPenPrompt).build(stage, ctx)
		pushState({ pen = { COMMON, RARE, UNCOMMON }, penCapacity = 3, fullPen = RARE })
	end)

	it("moves the rows of the beasts that stay, and keeps the one that arrives", function()
		local new, sold = piece("Choice0"), piece("Choice1")
		local second, third = piece("Choice2"), piece("Choice3")
		pushState({ pen = { RARE, UNCOMMON, COMMON } })

		expect(piece("Choice0")).toBe(new)
		expect(piece("Choice1")).toBe(second)
		expect(piece("Choice2")).toBe(third)
		expect(piece("Choice3")).toBe(sold)
		-- The one that makes the least goes first, and of two alike the one that arrives.
		local orders = {}
		for _, card in { sold, third, new, second } do
			table.insert(orders, card.LayoutOrder)
		end
		expect(orders).toEqual({ 1, 2, 3, 4 })
	end)

	it("sells the beast of a row that moved, at its new place", function()
		pushState({ pen = { RARE, UNCOMMON } })
		press(piece("Choice2"), "SellButton")
		ClientHarness.advance(harness, 0.5)
		press(piece("Choice2"), "SellButton")

		expect(harness.sent[1].args).toMatchObject({ index = 2 })
	end)

	it(
		"builds the row again when another beast arrives, and never takes one of the pen for it",
		function()
			local new, rare = piece("Choice0"), piece("Choice2")
			pushState({ fullPen = COMMON })

			expect(new.Parent).toBeNil()
			expect(piece("Choice2")).toBe(rare)
			expect(Probe.shows(piece("Choice0"), "NEW")).toBe(true)
			expect(Probe.shows(piece("Choice1"), "NEW")).toBe(false)
		end
	)
end)
