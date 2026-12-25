--!strict
-- Tests for PeddlerPanel: the three things of the visit, what each one is and costs, and buying one (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local ThemePeddler = require(UI.ThemePeddler)
-- What his name takes in the header, as measured in Studio, on the reference screen.
local NAME_WIDTH = 276

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Instance
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	watch = Probe.watch()
	harness = ClientHarness.new()
	stage = Stage.mount()
	ctx = ClientHarness.boot(harness)
	screen = require(UI.Panels.PeddlerPanel).build(stage, ctx)
	root = screen.instance
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function open(coins: number, offers: { Peddler.Offer }?)
	PeddlerScene.open(harness, coins)
	if offers then
		PeddlerScene.stock(harness, offers)
	end
	ctx.PanelControls.open("Peddler")
	ClientHarness.advance(harness, 0)
end

local function card(shelf: number): Instance
	return assert(
		root:FindFirstChild(`Shelf{shelf}Card`, true),
		`expected the card of shelf {shelf}`
	)
end

local function press(shelf: number)
	Probe.handlers(watch, card(shelf), "BuyButton").activate(nil)
end

describe("PeddlerPanel", function()
	it("says what each thing is and what it costs", function()
		open(1e6)
		expect(Probe.shows(card(1), "Energy Drink")).toBe(true)
		expect(Probe.buttonText(card(1), "BuyButton")).toBe("1,000")
		expect(Probe.shows(card(2), "Dandy Dozer")).toBe(true)
		expect(Probe.shows(card(2), "4.5/s")).toBe(true)
		expect(Probe.shows(card(3), "Snorehorn")).toBe(true)
		expect(Probe.shows(card(3), "Crystal")).toBe(true)
		expect(Probe.buttonText(card(3), "BuyButton")).toBe("29K")
	end)
end)

describe("The room in PeddlerPanel", function()
	it("has the three in the middle of the window", function()
		open(1e6)
		local cards = assert(root:FindFirstChild("Cards", true), "expected the shelf") :: GuiObject
		local first, last = card(1) :: GuiObject, card(3) :: GuiObject
		local left = first.AbsolutePosition.X - cards.AbsolutePosition.X
		local right = cards.AbsolutePosition.X
			+ cards.AbsoluteSize.X
			- last.AbsolutePosition.X
			- last.AbsoluteSize.X
		expect(math.abs(left - right)).toBeLessThan(2)
	end)

	it("keeps the time clear of his name", function()
		open(1e6)
		local header = assert(root:FindFirstChild("Header", true), "expected the header")
		local text: TextLabel? = nil
		for _, child in header:GetDescendants() do
			if child:IsA("TextLabel") and child.Text == "Snoozy Sam" then
				text = child
			end
		end
		local pill = assert(header:FindFirstChild("Time", true), "expected the time") :: GuiObject
		local name = assert(text, "expected his name")
		-- In pixels of the reference screen. The bounds of the text would not do: here its font may not be loaded yet.
		local scale = pill.AbsoluteSize.Y / ThemePeddler.Time.Size.Y
		local room = (pill.AbsolutePosition.X - name.AbsolutePosition.X) / scale
		expect(room).toBeGreaterThan(NAME_WIDTH)
	end)
end)

describe("What PeddlerPanel says", function()
	it("says what a bag of Speed and a Second Chance give", function()
		open(1e6, {
			{ goods = "Speed", price = 900, amount = 300, isSold = false },
			{
				goods = "Beast",
				price = 800,
				species = "meadow_common",
				mutation = "Golden",
				isSold = false,
			},
			{ goods = "Chance", price = 6000, isSold = false },
		})
		expect(Probe.shows(card(1), "+300 Speed")).toBe(true)
		expect(Probe.shows(card(3), "Second Chance")).toBe(true)
	end)

	it("says how long he stays", function()
		open(1e6)
		PeddlerScene.goTo(harness, PeddlerScene.moment(harness).closesAt - 65)
		expect(Probe.shows(root, "Leaves in 1:05")).toBe(true)
	end)
end)

describe("The buttons of PeddlerPanel", function()
	it("asks the server for what the player presses", function()
		open(1e6)
		press(2)
		local sent = harness.sent[#harness.sent]
		expect(sent.name).toBe("BuyFromPeddler")
		expect(sent.args).toEqual({ visit = PeddlerScene.moment(harness).visit, shelf = 2 })
	end)

	it("says how many coins are missing, and asks for nothing then", function()
		open(500)
		expect(Probe.buttonText(card(1), "BuyButton")).toBe("Need 500")
		press(1)
		expect(harness.sent).toEqual({})
	end)

	it("marks what the player already took", function()
		local offers = table.clone(PeddlerScene.offers) :: { any }
		offers[1] = { goods = "Drink", price = 1000, isSold = true }
		open(1e6, offers)
		expect(Probe.buttonText(card(1), "BuyButton")).toBe("Got it!")
		expect(Probe.isEnabled(card(1), "BuyButton")).toBe(false)
		expect(Probe.isEnabled(card(2), "BuyButton")).toBe(true)
	end)

	it("says before the press that a beast has no room", function()
		open(1e6)
		Steps.push(harness, { pen = Steps.pen(10) })
		expect(Probe.buttonText(card(2), "BuyButton")).toBe("Pen is full!")
		press(2)
		expect(harness.sent).toEqual({})
		expect(Probe.buttonText(card(1), "BuyButton")).toBe("1,000")
	end)
end)
