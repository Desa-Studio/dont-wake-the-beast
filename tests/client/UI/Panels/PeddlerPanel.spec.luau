--!strict
-- Tests for PeddlerPanel: the three things of the visit, what each one is and costs, and buying one (spec 009, K).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Copy = require(ReplicatedStorage.Shared.Config.Copy)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Peddler = require(ReplicatedStorage.Shared.Types.Peddler)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local PeddlerScene = require(ReplicatedStorage.Tests.client.PeddlerScene)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)
local Words = require(ReplicatedStorage.Tests.client.Words)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local NAME = Copy.Peddler.Name
-- Longer than the window takes to open, in the time of the tweens.
local OPEN_SECONDS = 0.45
-- What the outline of the letters of a title sticks out, in px.
local OUTLINE = 5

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
		expect(Probe.shows(card(3), "Golden")).toBe(true)
		expect(Probe.buttonText(card(3), "BuyButton")).toBe("22K")
	end)
end)

describe("The room in PeddlerPanel", function()
	it("has the three in the middle of the window", function()
		open(1e6)
		local cards = assert(root:FindFirstChild("Cards", true), "expected the shelf") :: GuiObject
		local first, last = card(1) :: GuiObject, card(3) :: GuiObject
		Stage.still(stage)
		local left = first.AbsolutePosition.X - cards.AbsolutePosition.X
		local right = cards.AbsolutePosition.X
			+ cards.AbsoluteSize.X
			- last.AbsolutePosition.X
			- last.AbsoluteSize.X
		expect(math.abs(left - right)).toBeLessThan(2)
	end)
end)

-- How far his name, as `language` says it, is from the time in the header, in px: less than 0 is over it.
local function gapToTime(language: Words.Language?): number
	local header = assert(root:FindFirstChild("Header", true), "expected the header")
	local pill = assert(header:FindFirstChild("Time", true), "expected the time") :: GuiObject
	local right = -math.huge
	for _, label in header:GetDescendants() do
		if label:IsA("TextLabel") and not label:IsDescendantOf(pill) and label.Text ~= "X" then
			label.Text = if language then Words.of(language, NAME) else NAME
			-- One frame for the engine to lay it out.
			task.wait()
			right = math.max(right, label.AbsolutePosition.X + label.TextBounds.X)
		end
	end
	assert(right > -math.huge, "expected his name in the header")
	return pill.AbsolutePosition.X - right
end

describe("The header of PeddlerPanel", function()
	-- The scale App gives a phone or a small window, a tablet and a large screen. The largest letters of the
	-- title are as large on all of them.
	for _, scale in { 0.79, 1, 1.18 } do
		it(`keeps his name clear of the time in every language, at {scale}`, function()
			screen.destroy()
			local layer = Instance.new("Frame")
			layer.Size = UDim2.fromOffset(1050, 727)
			local grown = Instance.new("UIScale")
			grown.Scale = scale
			grown.Parent = layer
			layer.Parent = stage
			-- Until the engine has the font it measures another one.
			Words.of("longest", NAME)
			screen = require(UI.Panels.PeddlerPanel).build(layer, ctx)
			root = screen.instance
			open(1e6)
			Stage.playOut(OPEN_SECONDS)

			local gaps: { [string]: number } = {
				English = gapToTime(),
				Spanish = gapToTime("es"),
				Portuguese = gapToTime("pt"),
			}

			local over = {}
			for language, gap in gaps do
				if gap < OUTLINE then
					table.insert(over, `{language}: {math.round(gap)} px`)
				end
			end
			expect(table.concat(over, ", ")).toBe("")
		end)
	end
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
