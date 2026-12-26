--!strict
-- Tests for what the window of a full pen offers first (spec 012, BK): more room, and then the beast that makes the least;
-- and for the way back to it for who closed it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local TEXTS = Copy.Panels.FullPen
local PRICE = Upgrades.Pen.Prices[1]
-- What each makes: 8, 1 and 3 coins; and the one that arrives, the best of them.
local PEN = {
	{ species = "meadow_rare" },
	{ species = "meadow_common" },
	{ species = "meadow_uncommon" },
}
local EPIC = { species = "meadow_epic" }

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local watch: Probe.Watch
local screen: ClientContext.ScreenHandle
local line: ClientContext.ScreenHandle

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
	screen = require(UI.Panels.FullPenPrompt).build(stage, ctx)
	line = require(UI.Hud.GoalLine).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	line.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- An Epic arrives at the full pen of a player with `coins` and the Pen upgrade at `level`.
local function arrive(coins: number, level: number?)
	local levels =
		{ Pen = level or 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
	ShopSteps.pushRaw(harness, {
		goals = 1,
		pen = PEN,
		penCapacity = 3,
		coins = coins,
		upgrades = levels,
		trip = { { id = "b1", species = "meadow_epic", value = 90, at = 1000, rate = 0 } },
		fullPen = EPIC,
	})
	ClientHarness.advance(harness, 1)
end

-- The cards of the shelf, from the left.
local function shown(): { string }
	local shelf = assert(screen.instance:FindFirstChild("Beasts", true), "expected the shelf")
	local places: { Frame } = {}
	for _, place in shelf:GetChildren() do
		if place:IsA("Frame") then
			table.insert(places, place)
		end
	end
	table.sort(places, function(a: Frame, b: Frame): boolean
		return a.LayoutOrder < b.LayoutOrder
	end)
	local names = {}
	for _, place in places do
		table.insert(names, place.Name)
	end
	return names
end

local function pressSell(index: number)
	local card = assert(screen.instance:FindFirstChild(`Choice{index}`, true), "expected the card")
	Probe.handlers(watch, card, "SellButton").activate(nil)
end

local function buy()
	Probe.handlers(watch, screen.instance, "BuyButton").activate(nil)
end

describe("The window of a full pen", function()
	it("offers more room first, and then to sell the one that makes the least", function()
		arrive(PRICE)
		expect(shown()).toEqual({ "PenCard", "Choice2", "Choice3", "Choice1", "Choice0" })
		expect(Probe.shows(screen.instance, TEXTS.Grow)).toBe(true)
		expect(Probe.shows(screen.instance, "10 → 15")).toBe(true)
	end)

	it("buys the room with one press, right there", function()
		arrive(PRICE)
		buy()
		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyUpgrade" })
		expect(harness.sent[1].args).toEqual({ name = "Pen" })
	end)

	it("puts the room last without the coins, and offers none at the top level", function()
		arrive(PRICE - 1)
		expect(shown()).toEqual({ "Choice2", "Choice3", "Choice1", "Choice0", "PenCard" })
		expect(Probe.shows(screen.instance, TEXTS.Message)).toBe(true)
		buy()
		expect(harness.sent).toEqual({})

		arrive(1e6, Upgrades.Pen.MaxLevel)
		expect(shown()).toEqual({ "Choice2", "Choice3", "Choice1", "Choice0" })
	end)

	it("does not take for a purchase the press that was under way as it opened", function()
		arrive(PRICE)
		ctx.PanelControls.close()
		ctx.PanelControls.open("FullPen")
		buy()
		expect(harness.sent).toEqual({})
		ClientHarness.advance(harness, 1)
		buy()
		expect(#harness.sent).toBe(1)
	end)
end)

describe("Who made more room", function()
	it("does not see the window again on the next trips", function()
		arrive(PRICE)
		buy()
		local levels = { Pen = 1, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
		local pen = table.clone(PEN) :: { { species: string } }
		table.insert(pen, EPIC)
		ShopSteps.pushRaw(harness, { upgrades = levels, penCapacity = 8, coins = 0 })
		ShopSteps.pushRaw(harness, { pen = pen, trip = {} }, { "fullPen" })
		expect(ctx.PanelControls.current()).toBeNil()
		for _ = 1, 4 do
			ShopSteps.carry(harness, 1)
			table.insert(pen, EPIC)
			ShopSteps.pushRaw(harness, { pen = table.clone(pen), trip = {} })
			expect(ctx.PanelControls.current()).toBeNil()
		end
	end)
end)

describe("The window of a full pen that is open", function()
	it("puts the room first as the coins come, once the player leaves the cards alone", function()
		arrive(PRICE - 1)
		pressSell(2)
		local before = shown()
		ShopSteps.pushRaw(harness, { coins = PRICE })
		ClientHarness.advance(harness, 0.5)
		-- A sale waits for its second press: no card moves under the finger.
		expect(shown()).toEqual(before)
		expect(Probe.shows(screen.instance, TEXTS.Grow)).toBe(true)

		ClientHarness.advance(harness, require(UI.Theme).Panels.ConfirmSeconds)
		ClientHarness.advance(harness, 0.3)
		expect(shown()).toEqual({ "PenCard", "Choice2", "Choice3", "Choice1", "Choice0" })
	end)

	it("does not take for a purchase the press on the card that was there", function()
		arrive(PRICE - 1)
		ClientHarness.advance(harness, 5)
		ShopSteps.pushRaw(harness, { coins = PRICE })
		expect(shown()[1]).toBe("PenCard")
		buy()
		expect(harness.sent).toEqual({})
		ClientHarness.advance(harness, 1.5)
		buy()
		expect(#harness.sent).toBe(1)
	end)
end)

describe("The window of a full pen that somebody uses", function()
	it("does not move while the server sells the room, bought where it was", function()
		Probe.holdAnswer(harness, "BuyUpgrade", "no_coins")
		arrive(PRICE - 1)
		ClientHarness.advance(harness, 5)
		pressSell(2)
		ShopSteps.pushRaw(harness, { coins = PRICE })
		buy()
		expect(ClientHarness.sentNames(harness)).toEqual({ "BuyUpgrade" })
		ClientHarness.advance(harness, 5)
		ClientHarness.advance(harness, 0.1)
		expect(shown()[1]).toBe("Choice2")
	end)

	it("leaves the cards where they are for who looks at the others", function()
		arrive(PRICE - 1)
		ClientHarness.advance(harness, 5)
		local shelf = screen.instance:FindFirstChild("Beasts", true) :: ScrollingFrame
		shelf.CanvasPosition = Vector2.new(150, 0)
		task.wait()
		ShopSteps.pushRaw(harness, { coins = PRICE })
		ClientHarness.advance(harness, 5)
		expect(shown()[1]).toBe("Choice2")
		shelf.CanvasPosition = Vector2.zero
		task.wait()
		ClientHarness.advance(harness, 5)
		expect(shown()[1]).toBe("PenCard")
	end)

	it(
		"gives the focus of a gamepad to a beast, whose sale asks twice, and not to the room",
		function()
			arrive(PRICE)
			local function orderOf(card: string, name: string): number
				local place = assert(screen.instance:FindFirstChild(card, true), `expected {card}`)
				local button = place:FindFirstChild(name, true)
				assert(button and button:IsA("GuiButton"), `expected {name}`)
				return button.SelectionOrder
			end
			expect(orderOf("PenCard", "BuyButton")).toBeGreaterThan(
				orderOf("Choice2", "SellButton")
			)
		end
	)
end)

describe("Who closes the window of a full pen", function()
	it("reads that it is full, and a press opens it again", function()
		arrive(PRICE)
		local root = line.instance :: Frame
		expect(root.Visible).toBe(false)
		ctx.PanelControls.close()
		expect(root.Visible).toBe(true)
		expect(Probe.buttonText(root, "GoalButton")).toBe(TEXTS.Title)

		Probe.handlers(watch, root, "GoalButton").activate(nil)
		expect(ctx.PanelControls.current()).toBe("FullPen")
	end)

	it("reads it no more once the beast is not waiting there", function()
		arrive(PRICE)
		ctx.PanelControls.close()
		expect((line.instance :: Frame).Visible).toBe(true)
		ShopSteps.pushRaw(harness, {}, { "fullPen" })
		expect((line.instance :: Frame).Visible).toBe(false)
	end)
end)
