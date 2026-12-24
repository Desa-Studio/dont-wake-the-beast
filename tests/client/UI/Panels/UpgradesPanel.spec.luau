--!strict
-- Tests for UpgradesPanel: the panel of the upgrades bought with coins, with level, effect and price.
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
-- Feeder at 2 of 5 (next level 900), Calm Kit at its top level, the rest at 0.
local LEVELS =
	table.freeze({ Pen = 0, Feeder = 2, CalmKit = 3, SoftGrip = 0, Cage = 0, Suspension = 0 })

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
	screen = require(UI.Panels.UpgradesPanel).build(stage, ctx)
	ctx.PanelControls.open("Upgrades")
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

local function card(name: string): Instance
	return assert(screen.instance:FindFirstChild(`{name}Card`, true), `expected the card of {name}`)
end

-- How many pips of the card of `name` are lit, and how many it has.
local function pips(name: string): (number, number)
	local lit, all = 0, 0
	for _, piece in card(name):GetDescendants() do
		if piece.Name == "On" and piece:IsA("Frame") then
			all += 1
			lit += if piece.Visible then 1 else 0
		end
	end
	return lit, all
end

-- What is drawn of the card of `name`, which is what moves.
local function faceOf(name: string): Frame
	local face = card(name):FindFirstChild("Face")
	assert(face and face:IsA("Frame"), `expected the face of {name}`)
	return face
end

-- How far to a side the card of `name` is while it shakes.
local function offsetOf(name: string): number
	return faceOf(name).Position.X.Offset
end

describe("UpgradesPanel", function()
	it("shows level, next effect and price of each upgrade", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		local feeder = card("Feeder")
		expect(Probe.shows(feeder, "Feeder")).toBe(true)
		expect({ pips("Feeder") }).toEqual({ 2, 5 })
		-- What the next level changes, before and after.
		expect(Probe.shows(feeder, "+20% → +30%")).toBe(true)
		expect(Probe.shows(feeder, "More coins")).toBe(true)
		expect(Probe.buttonText(feeder, "BuyButton")).toBe("900")
		expect(Probe.shows(card("SoftGrip"), "Soft Grip")).toBe(true)
		expect(Probe.buttonText(card("Pen"), "BuyButton")).toBe("400")
	end)

	it("shows MAX and what it gives at the top level", function()
		pushState({ upgrades = LEVELS, coins = 200 })

		expect(Probe.buttonText(card("CalmKit"), "BuyButton")).toBe("MAX")
		expect(Probe.shows(card("CalmKit"), "5")).toBe(true)
		expect({ pips("CalmKit") }).toEqual({ 3, 3 })
		expect(Probe.isEnabled(card("CalmKit"), "BuyButton")).toBe(false)
	end)

	it("says on the button how many coins are missing", function()
		pushState({ upgrades = LEVELS, coins = 250 })
		expect(Probe.buttonText(card("Pen"), "BuyButton")).toBe("Need 150")
		expect(Probe.buttonText(card("SoftGrip"), "BuyButton")).toBe("120")

		-- The button is not dead: its card shakes, and asks the server for nothing. No message covers
		-- the title to say again what the button says.
		expect(Probe.isEnabled(card("Pen"), "BuyButton")).toBe(true)
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		Probe.handlers(watch, card("Pen"), "BuyButton").activate(nil)
		expect(harness.sent).toEqual({})
		expect(#show.mock.calls).toBe(0)
		expect(offsetOf("Pen")).never.toBe(0)

		pushState({ coins = 400 })
		expect(Probe.buttonText(card("Pen"), "BuyButton")).toBe("400")
	end)
end)

describe("UpgradesPanel shelf", function()
	it("starts with the cheapest one, which a new player can pay", function()
		pushState({ upgrades = LEVELS, coins = 200 })
		local cards: { Frame } = {}
		for _, name in { "Pen", "Feeder", "CalmKit", "SoftGrip", "Cage", "Suspension" } do
			table.insert(cards, card(name) :: Frame)
		end
		table.sort(cards, function(a: Frame, b: Frame): boolean
			return a.LayoutOrder < b.LayoutOrder
		end)
		local names = {}
		for _, one in cards do
			table.insert(names, one.Name)
		end

		-- By their first price, whatever level the player has: a card stays where it was.
		expect(names).toEqual({
			"FeederCard",
			"SoftGripCard",
			"CalmKitCard",
			"PenCard",
			"SuspensionCard",
			"CageCard",
		})
	end)
end)

describe("UpgradesPanel without a cart", function()
	it("locks Cage and Suspension, and a press says which rebirth gives the cart", function()
		pushState({ upgrades = LEVELS, coins = 100000 })
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")

		for _, name in { "Cage", "Suspension" } do
			local padlock = card(name):FindFirstChild("Padlock", true)
			expect(Probe.buttonText(card(name), "BuyButton")).toBe("Needs a cart")
			expect(padlock and padlock:IsA("Frame") and padlock.Visible).toBe(true)
			show.mockClear()
			Probe.handlers(watch, card(name), "BuyButton").activate(nil)
			expect(show.mock.calls).toEqual({ { "You get a cart at rebirth 2!", "bad" } })
		end
		expect(harness.sent).toEqual({})
	end)

	it("Buy sends BuyUpgrade", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		Probe.handlers(watch, card("Feeder"), "BuyButton").activate(nil)

		expect(harness.sent[1]).toEqual(expect.objectContaining({ name = "BuyUpgrade" }))
		expect(harness.sent[1].args).toEqual({ name = "Feeder" })
	end)
end)

local function press(name: string)
	Probe.handlers(watch, card(name), "BuyButton").activate(nil)
end

describe("UpgradesPanel requests", function()
	it("says nothing at the second tap of the press that bought", function()
		pushState({ upgrades = LEVELS, coins = 400 })
		press("Pen")
		pushState({ coins = 0 })

		ClientHarness.advance(harness, 0.2)
		press("Pen")
		expect(offsetOf("Pen")).toBe(0)
		ClientHarness.advance(harness, 0.2)
		press("Pen")
		expect(offsetOf("Pen")).never.toBe(0)
	end)

	it("gives the button back when the server never answers", function()
		harness.answers.BuyUpgrade = function(): unknown
			return coroutine.yield()
		end
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		expect(Probe.isEnabled(card("Feeder"), "BuyButton")).toBe(false)
		ClientHarness.advance(harness, 8.1)
		expect(Probe.isEnabled(card("Feeder"), "BuyButton")).toBe(true)
	end)
end)

describe("UpgradesPanel double taps", function()
	it("sends one request for a double tap", function()
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		ClientHarness.advance(harness, 0.1)
		press("Feeder")
		expect(#harness.sent).toBe(1)

		-- Another one is not the same tap.
		press("SoftGrip")
		ClientHarness.advance(harness, 1)
		press("Feeder")
		expect(#harness.sent).toBe(3)
	end)

	it("lets the player try again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "too_soon")
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		expect(Probe.isEnabled(card("Feeder"), "BuyButton")).toBe(false)
		expect(Probe.isEnabled(card("SoftGrip"), "BuyButton")).toBe(true)
		answer()

		expect(Probe.isEnabled(card("Feeder"), "BuyButton")).toBe(true)
		ClientHarness.advance(harness, 1)
		press("Feeder")
		expect(#harness.sent).toBe(2)
	end)
end)

describe("UpgradesPanel moments", function()
	local function glows(name: string): boolean
		local glow = card(name):FindFirstChild("MomentGlow", true)
		assert(glow and glow:IsA("Frame"), `expected the glow of {name}`)
		return glow.Visible
	end

	it("celebrates the level bought, on its card, and not the levels that come first", function()
		pushState({ upgrades = LEVELS, coins = 5000 })
		local before = glows("Feeder")
		pushState({
			upgrades = { Pen = 0, Feeder = 3, CalmKit = 3, SoftGrip = 0, Cage = 0, Suspension = 0 },
		})

		expect(before).toBe(false)
		expect(glows("Feeder")).toBe(true)
		expect(glows("Pen")).toBe(false)
	end)

	it("shakes the card whose purchase is refused", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "too_soon")
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		local hasMoved = Probe.motionOf(faceOf("Feeder"))
		task.wait()
		local before = hasMoved()
		answer()

		expect({ before, hasMoved() }).toEqual({ false, true })
		expect(Stage.settle(function()
			return offsetOf("Feeder")
		end, 0)).toBe(0)
	end)
end)

describe("UpgradesPanel refusals", function()
	it("shakes only that card when the level of another came before its answer", function()
		harness.answers.BuyUpgrade = function(): unknown
			return coroutine.yield()
		end
		pushState({ upgrades = LEVELS, coins = 5000 })
		press("Pen")
		pushState({
			upgrades = { Pen = 1, Feeder = 2, CalmKit = 3, SoftGrip = 0, Cage = 0, Suspension = 0 },
		})
		-- The first request is given up, with no refusal, and the next one is refused.
		ClientHarness.advance(harness, 8.1)
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "too_soon")
		press("Feeder")
		local feeder, pen = Probe.motionOf(faceOf("Feeder")), Probe.motionOf(faceOf("Pen"))
		answer()

		expect({ feeder(), pen() }).toEqual({ true, false })
	end)

	it("keeps nothing of a purchase answered after the window closed", function()
		local answer = Probe.holdAnswer(harness, "BuyUpgrade", "too_soon")
		pushState({ upgrades = LEVELS, coins = 5000 })

		press("Feeder")
		ctx.PanelControls.close()
		local hasMoved = Probe.motionOf(faceOf("Feeder"))
		answer()
		local shaken = hasMoved()
		ctx.PanelControls.open("Upgrades")

		expect(shaken).toBe(false)
		expect(Probe.isEnabled(card("Feeder"), "BuyButton")).toBe(true)
		expect(Probe.buttonText(card("Feeder"), "BuyButton")).toBe("900")
	end)
end)

describe("UpgradesPanel on a phone", function()
	it("shows three whole cards at least, and that there are more", function()
		pushState({ upgrades = LEVELS, coins = 5000 })
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		local phone = require(UI.Panels.UpgradesPanel).build(layer, ctx)
		task.wait()

		local shelf = phone.instance:FindFirstChild("Cards", true)
		assert(shelf and shelf:IsA("ScrollingFrame"), "expected the shelf")
		local right = shelf.AbsolutePosition.X + shelf.AbsoluteWindowSize.X
		local whole, begun = 0, 0
		for _, place in shelf:GetChildren() do
			if place:IsA("Frame") then
				local from = place.AbsolutePosition.X
				begun += if from < right then 1 else 0
				whole += if from + place.AbsoluteSize.X <= right then 1 else 0
			end
		end
		expect(whole).toBeGreaterThanOrEqual(3)
		expect(begun).toBeGreaterThan(whole)
		phone.destroy()
	end)
end)

describe("UpgradesPanel state", function()
	it("shows it is loading before the state arrives", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)
		expect(Probe.shows(screen.instance, "Feeder")).toBe(false)

		pushState({ upgrades = LEVELS, coins = 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(Probe.shows(screen.instance, "Feeder")).toBe(true)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		pushState({ upgrades = {}, coins = 0 / 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)

		pushState({ upgrades = LEVELS, coins = 5000 })
		pushState({ upgrades = { Feeder = 0 / 0 }, coins = {} })
		expect({ pips("Feeder") }).toEqual({ 2, 5 })
		expect(Probe.buttonText(card("Feeder"), "BuyButton")).toBe("900")
	end)
end)

describe("UpgradesPanel with a cart", function()
	it("sells Cage and Suspension to a player who has one", function()
		pushState({ upgrades = LEVELS, coins = 1000000 })
		local before = Probe.buttonText(card("Cage"), "BuyButton")

		pushState({
			cart = {
				index = 1,
				slots = 2,
				mode = "parked",
				cage = { value = 100, at = 1000, rate = 0 },
				cageMax = 100,
			},
		})

		expect(before).toBe("Needs a cart")
		expect(Probe.buttonText(card("Cage"), "BuyButton")).toBe("2,000")
		expect(Probe.buttonText(card("Suspension"), "BuyButton")).toBe("1,500")
		for _, name in { "Cage", "Suspension" } do
			expect(Probe.isEnabled(card(name), "BuyButton")).toBe(true)
		end
	end)
end)
