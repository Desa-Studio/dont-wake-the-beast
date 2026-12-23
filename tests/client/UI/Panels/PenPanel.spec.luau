--!strict
-- Tests for PenPanel: the panel of the player's pen, its beasts, what they make and their sale.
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
-- A Common, a Golden Rare (8 x 2 = 16 coins per second, sold for 960) and an Uncommon.
local PEN = {
	{ species = "meadow_common" },
	{ species = "meadow_rare", mutation = "Golden" },
	{ species = "meadow_uncommon" },
}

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
	screen = require(UI.Panels.PenPanel).build(stage, ctx)
	ctx.PanelControls.open("Pen")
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

local function press(name: string)
	Probe.handlers(watch, screen.instance, name).activate(nil)
end

describe("PenPanel", function()
	it("lists each beast with its name and coins per second, and the pen as 3/10", function()
		pushState({ pen = PEN, penCapacity = 10 })

		local root = screen.instance
		for _, text in { "Meadow Snoozer", "1/s", "Golden Snorehorn", "16/s", "Dandy Dozer", "3/s" } do
			expect(Probe.shows(root, text)).toBe(true)
		end
		expect(Probe.shows(root, "3/10")).toBe(true)
		expect(Probe.shows(root, "Your pen is empty. Bring a beast home!")).toBe(false)
	end)

	it("tells the player how to fill an empty pen", function()
		pushState({ pen = {}, penCapacity = 10 })

		expect(Probe.shows(screen.instance, "Your pen is empty. Bring a beast home!")).toBe(true)
		expect(Probe.shows(screen.instance, "0/10")).toBe(true)
	end)
end)

describe("PenPanel column", function()
	it("keeps the pen space, the chosen beast and its sale button inside the column", function()
		pushState({ pen = PEN, penCapacity = 10 })
		press("Slot2")

		local column = assert(screen.instance:FindFirstChild("Detail", true), "expected the column")
		expect(Probe.outside(column)).toEqual({})
	end)
end)

describe("PenPanel sizes", function()
	-- The text of the tag on the slot at `index`, or nil when it has none.
	local function tagOf(index: number): string?
		local slot = screen.instance:FindFirstChild(`Slot{index}`, true)
		local tag = slot and slot:FindFirstChild("Tag", true)
		return if tag then Probe.texts(tag)[1] else nil
	end

	it("names the size", function()
		pushState({
			pen = {
				{ species = "meadow_rare", mutation = "Golden", size = "Large" },
				{ species = "meadow_rare", size = "Small" },
				{ species = "meadow_rare" },
			},
			penCapacity = 10,
		})

		for _, text in { "Big Golden Snorehorn", "Tiny Snorehorn", "Snorehorn" } do
			expect(Probe.shows(screen.instance, text)).toBe(true)
		end
	end)

	it("tags a large and a small one and leaves a normal one alone", function()
		pushState({
			pen = {
				{ species = "meadow_rare", size = "Large" },
				{ species = "meadow_rare", size = "Small" },
				{ species = "meadow_rare" },
			},
			penCapacity = 10,
		})

		expect({ tagOf(1), tagOf(2) }).toEqual({ "BIG", "TINY" })
		expect(tagOf(3)).toBeNil()
	end)
end)

describe("PenPanel sizes and money", function()
	it("shows what a large one makes and sells for", function()
		pushState({ pen = { { species = "meadow_rare", size = "Large" } }, penCapacity = 10 })
		press("Slot1")

		expect(Probe.shows(screen.instance, "12/s")).toBe(true)
		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sell for 720")
	end)

	it("does not round what a small one makes down to nothing", function()
		pushState({ pen = { { species = "meadow_common", size = "Small" } }, penCapacity = 10 })

		expect(Probe.shows(screen.instance, "0.8/s")).toBe(true)
	end)

	it("drops the choice when another size takes the place of the chosen beast", function()
		pushState({ pen = { { species = "meadow_common", size = "Large" } }, penCapacity = 10 })
		press("Slot1")
		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sell for 90")

		pushState({ pen = { { species = "meadow_common" } } })
		press("Slot1")

		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sell for 60")
	end)
end)

describe("PenPanel names", function()
	it("keeps the longest name inside the column", function()
		local longest = { species = "meadow_common", mutation = "Crystal", size = "Small" }
		pushState({ pen = { longest }, penCapacity = 10 })
		press("Slot1")

		local column = assert(screen.instance:FindFirstChild("Detail", true), "expected the column")
		expect(Probe.outside(column)).toEqual({})
	end)
end)

describe("PenPanel sale", function()
	it("sells only on a second press within 3 s", function()
		pushState({ pen = PEN, penCapacity = 10 })
		press("Slot2")
		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sell for 960")

		press("SellButton")
		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sure? Sell for 960")
		expect(ClientHarness.sentNames(harness)).toEqual({})

		ClientHarness.advance(harness, 2)
		press("SellButton")

		expect(harness.sent[1].args).toEqual({
			index = 2,
			species = "meadow_rare",
			mutation = "Golden",
		})
	end)
end)

describe("PenPanel sale that waits", function()
	it("takes a double tap for one press, and still sells at the next one", function()
		pushState({ pen = PEN, penCapacity = 10 })
		press("Slot2")

		press("SellButton")
		ClientHarness.advance(harness, 0.2)
		press("SellButton")
		expect(ClientHarness.sentNames(harness)).toEqual({})
		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sure? Sell for 960")

		ClientHarness.advance(harness, 0.2)
		press("SellButton")
		expect(ClientHarness.sentNames(harness)).toEqual({ "SellBeast" })
	end)

	it("goes back to Sell after 3 s without the second press", function()
		pushState({ pen = PEN, penCapacity = 10 })
		press("Slot2")
		press("SellButton")

		ClientHarness.advance(harness, 3)
		expect(Probe.buttonText(screen.instance, "SellButton")).toBe("Sell for 960")

		press("SellButton")
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("keeps each card on its own place after a sale from the middle", function()
		local common, uncommon = { species = "meadow_common" }, { species = "meadow_uncommon" }
		pushState({ pen = { common, uncommon, common, common }, penCapacity = 10 })
		pushState({ pen = { common, common, common } })

		press("Slot2")
		press("SellButton")
		ClientHarness.advance(harness, 1)
		press("SellButton")

		expect(harness.sent[1].args).toEqual({ index = 2, species = "meadow_common" })
	end)
end)
