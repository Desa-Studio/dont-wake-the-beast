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

-- The card of the beast at `index` of the pen.
local function card(index: number): GuiObject
	local found = screen.instance:FindFirstChild(`Beast{index}`, true)
	assert(found and found:IsA("GuiObject"), `expected the card of the beast {index}`)
	return found
end

local function pressSell(index: number)
	Probe.handlers(watch, card(index), "SellButton").activate(nil)
end

local function sellText(index: number): string
	return Probe.buttonText(card(index), "SellButton")
end

describe("PenPanel", function()
	it("lists each beast with its name and coins per second, and the pen as 3/10", function()
		pushState({ pen = PEN, penCapacity = 10 })

		local root = screen.instance
		for index, texts in
			{
				{ "Meadow Snoozer", "1/s" },
				{ "Snorehorn", "Golden", "16/s" },
				{ "Dandy Dozer", "3/s" },
			}
		do
			for _, text in texts do
				expect(Probe.shows(card(index), text)).toBe(true)
			end
		end
		expect(Probe.shows(root, "3/10")).toBe(true)
		expect(Probe.shows(root, "Go catch a beast!")).toBe(false)
	end)

	it("tells the player how to fill an empty pen", function()
		pushState({ pen = {}, penCapacity = 10 })

		expect(Probe.shows(screen.instance, "Go catch a beast!")).toBe(true)
		expect(Probe.shows(screen.instance, "0/10")).toBe(true)

		-- Its button takes the player back to the game, with an arrow to the nearest beast.
		local lead = jest.spyOn(ctx.TutorialView, "leadToBeast")
		press("GoButton")
		expect(ctx.PanelControls.current()).toBeNil()
		expect(lead).toHaveBeenCalledTimes(1)
	end)
end)

describe("PenPanel drawings", function()
	local function isDrawn(index: number): boolean
		local port = card(index):FindFirstChild("Drawing", true)
		return port ~= nil and port:FindFirstChildWhichIsA("Model") ~= nil
	end

	it("draws the beasts in sight, and none while the window is closed", function()
		local pen = {}
		for index = 1, 30 do
			pen[index] = { species = "meadow_common" }
		end
		pushState({ pen = pen, penCapacity = 30 })
		task.wait()

		expect({ isDrawn(1), isDrawn(3), isDrawn(30) }).toEqual({ true, true, false })
		ctx.PanelControls.close()
		expect(isDrawn(1)).toBe(false)
	end)
end)

describe("PenPanel sizes", function()
	-- The text of the tag on the card at `index`, or nil when it has none.
	local function tagOf(index: number): string?
		local tag = card(index):FindFirstChild("Tag", true)
		return if tag then Probe.texts(tag)[1] else nil
	end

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

		expect(Probe.shows(card(1), "12/s")).toBe(true)
		expect(sellText(1)).toBe("Sell 720")
	end)

	it("does not round what a small one makes down to nothing", function()
		pushState({ pen = { { species = "meadow_common", size = "Small" } }, penCapacity = 10 })

		expect(Probe.shows(screen.instance, "0.8/s")).toBe(true)
	end)

	it("forgets the sale that asks when another size takes the place of its beast", function()
		pushState({ pen = { { species = "meadow_common", size = "Large" } }, penCapacity = 10 })
		pressSell(1)
		expect(sellText(1)).toBe("Sure? 90")

		pushState({ pen = { { species = "meadow_common" } } })
		expect(sellText(1)).toBe("Sell 60")
	end)
end)

describe("PenPanel sale", function()
	it("sells only on a second press within 3 s", function()
		pushState({ pen = PEN, penCapacity = 10 })
		expect(sellText(2)).toBe("Sell 960")

		pressSell(2)
		expect(sellText(2)).toBe("Sure? 960")
		expect(ClientHarness.sentNames(harness)).toEqual({})

		ClientHarness.advance(harness, 2)
		pressSell(2)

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
		pressSell(2)
		ClientHarness.advance(harness, 0.2)
		pressSell(2)
		expect(ClientHarness.sentNames(harness)).toEqual({})
		expect(sellText(2)).toBe("Sure? 960")

		ClientHarness.advance(harness, 0.2)
		pressSell(2)
		expect(ClientHarness.sentNames(harness)).toEqual({ "SellBeast" })
	end)

	it("goes back to Sell after 3 s without the second press", function()
		pushState({ pen = PEN, penCapacity = 10 })
		pressSell(2)

		ClientHarness.advance(harness, 3)
		expect(sellText(2)).toBe("Sell 960")

		pressSell(2)
		expect(ClientHarness.sentNames(harness)).toEqual({})
	end)

	it("keeps each card on its own place after a sale from the middle", function()
		local common, uncommon = { species = "meadow_common" }, { species = "meadow_uncommon" }
		pushState({ pen = { common, uncommon, common, common }, penCapacity = 10 })
		pushState({ pen = { common, common, common } })

		pressSell(2)
		ClientHarness.advance(harness, 1)
		pressSell(2)

		expect(harness.sent[1].args).toEqual({ index = 2, species = "meadow_common" })
	end)
end)

-- Two presses that sell the chosen beast.
local function sell()
	pressSell(2)
	ClientHarness.advance(harness, 1)
	pressSell(2)
end

describe("PenPanel requests", function()
	it("sends one request for a double tap", function()
		Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		pushState({ pen = PEN, penCapacity = 10 })

		sell()
		pressSell(2)
		ClientHarness.advance(harness, 1)
		pressSell(2)

		expect(ClientHarness.sentNames(harness)).toEqual({ "SellBeast" })
		expect(Probe.isEnabled(card(2), "SellButton")).toBe(false)
	end)
end)

describe("PenPanel while it sells", function()
	it("keeps to the beast that is being sold", function()
		Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		pushState({ pen = PEN, penCapacity = 10 })
		sell()

		pressSell(1)
		expect(sellText(2)).toBe("Selling…")
		expect(sellText(1)).toBe("Sell 60")
		expect(Probe.isEnabled(card(1), "SellButton")).toBe(false)
	end)
end)

describe("PenPanel while the pen changes", function()
	it("keeps every sale waiting when the pen changes before the answer", function()
		Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		pushState({ pen = PEN, penCapacity = 10 })
		sell()

		-- One more beast: the sale still waits, on its card.
		pushState({ pen = { PEN[1], PEN[2], PEN[3], { species = "meadow_epic" } } })
		expect({ sellText(1), sellText(2) }).toEqual({ "Sell 60", "Selling…" })
		expect(Probe.isEnabled(card(1), "SellButton")).toBe(false)

		-- The one sold is gone, and its answer has not come.
		pushState({ pen = { PEN[1], PEN[3], { species = "meadow_epic" } } })
		ClientHarness.advance(harness, 1)
		pressSell(1)
		ClientHarness.advance(harness, 1)
		pressSell(1)
		expect(sellText(1)).toBe("Sell 60")
		expect(Probe.isEnabled(card(1), "SellButton")).toBe(false)
		expect(#harness.sent).toBe(1)
	end)
end)

describe("PenPanel and its sales", function()
	it("asks about one beast at a time", function()
		pushState({ pen = PEN, penCapacity = 10 })
		pressSell(1)
		pressSell(2)

		expect({ sellText(1), sellText(2) }).toEqual({ "Sell 60", "Sure? 960" })
		expect(harness.sent).toEqual({})
	end)

	it("gives the sale back when the server never answers", function()
		harness.answers.SellBeast = function(): unknown
			return coroutine.yield()
		end
		pushState({ pen = PEN, penCapacity = 10 })
		sell()

		ClientHarness.advance(harness, 8.1)
		ClientHarness.advance(harness, 1.1)
		expect(sellText(2)).toBe("Sell 960")
		expect(Probe.isEnabled(card(2), "SellButton")).toBe(true)
	end)

	it("lets the player try again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		pushState({ pen = PEN, penCapacity = 10 })

		sell()
		expect(sellText(2)).toBe("Selling…")
		answer()

		expect(sellText(2)).toBe("Sell 960")
		sell()
		expect(#harness.sent).toBe(2)
	end)
end)

describe("PenPanel closed", function()
	it("forgets an armed confirmation when it closes", function()
		pushState({ pen = PEN, penCapacity = 10 })
		pressSell(2)

		ctx.PanelControls.close()
		ctx.PanelControls.open("Pen")
		ClientHarness.advance(harness, 1)
		expect(sellText(2)).toBe("Sell 960")
		pressSell(2)

		expect(harness.sent).toEqual({})
	end)
end)

describe("PenPanel state", function()
	it("shows it is loading before the state arrives", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)
		expect(Probe.shows(screen.instance, "0/10")).toBe(false)
		expect(Probe.shows(screen.instance, "Go catch a beast!")).toBe(false)

		pushState({ pen = PEN, penCapacity = 10 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(Probe.shows(screen.instance, "3/10")).toBe(true)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		pushState({ pen = { {} }, penCapacity = 0 / 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)

		pushState({ pen = PEN, penCapacity = 10 })
		pushState({ pen = { { species = 0 / 0 } }, penCapacity = {} })
		expect(Probe.shows(screen.instance, "3/10")).toBe(true)
		expect(Probe.shows(screen.instance, "Snorehorn")).toBe(true)
	end)

	it("shows a locked place with the level that opens it, and takes the player there", function()
		local levels = { Pen = 1, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
		pushState({ pen = PEN, penCapacity = 15, upgrades = levels })
		expect(Probe.shows(screen.instance, "Pen upgrade Lv 2")).toBe(true)

		press("LockedButton")
		expect(ctx.PanelControls.current()).toBe("Upgrades")

		pushState({
			upgrades = { Pen = 4, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 },
		})
		expect(screen.instance:FindFirstChild("LockedButton", true)).toBeNil()
	end)
end)
