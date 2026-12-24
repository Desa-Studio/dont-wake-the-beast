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

local function pressSell(index: number)
	Probe.handlers(watch, choice(index), "SellButton").activate(nil)
end

describe("FullPenPrompt focus", function()
	it("stays on its card for who walks in: W and the stick go up from it", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		for index = 0, 2 do
			local sell = choice(index):FindFirstChild("SellButton", true)
			assert(sell and sell:IsA("GuiButton"), `expected the button of the choice {index}`)
			expect(sell.NextSelectionUp).toBe(sell)
			expect(sell.NextSelectionDown).toBe(sell)
			expect(sell.NextSelectionRight).toBeNil()
		end
	end)
end)

describe("FullPenPrompt sizes", function()
	it("tells the big one from the normal one", function()
		local large = { species = "meadow_common", size = "Large" }
		pushState({ pen = { large, PEN[1] }, penCapacity = 2, fullPen = ARRIVING })

		expect(Probe.shows(choice(1), "Meadow Snoozer")).toBe(true)
		expect(Probe.shows(choice(1), "BIG")).toBe(true)
		expect(Probe.shows(choice(2), "Meadow Snoozer")).toBe(true)
		expect(Probe.shows(choice(2), "BIG")).toBe(false)
	end)

	it("offers the one that waits now when only its size is another", function()
		local large = { species = "meadow_common", size = "Large" }
		pushState({ pen = PEN, penCapacity = 2, fullPen = large })
		expect(Probe.buttonText(choice(0), "SellButton")).toBe("Sell 90")

		pushState({ fullPen = { species = "meadow_common" } })
		expect(Probe.buttonText(choice(0), "SellButton")).toBe("Sell 60")

		pushState({ pen = { large, PEN[2] } })
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sell 90")
	end)
end)

describe("FullPenPrompt sale", function()
	it("sells nothing at the first press: it asks, and only about the last one pressed", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		pressSell(1)
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sure? 60")
		pressSell(2)

		expect(harness.sent).toEqual({})
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sell 60")
		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Sure? 480")
	end)

	it("asks again once the time to confirm has run out", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })
		pressSell(2)

		harness.clock:advance(require(UI.Theme).Panels.ConfirmSeconds)
		harness.frame:Fire(1 / 60)
		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Sell 480")
		pressSell(2)

		expect(harness.sent).toEqual({})
	end)
end)

describe("FullPenPrompt sale that waits", function()
	it("takes a double tap for one press, and still sells at the next one", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		pressSell(2)
		ClientHarness.advance(harness, 0.2)
		pressSell(2)
		expect(harness.sent).toEqual({})
		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Sure? 480")

		ClientHarness.advance(harness, 0.2)
		pressSell(2)
		expect(ClientHarness.sentNames(harness)).toEqual({ "ResolveFullPen" })
	end)

	it("forgets the sale that waits when the player closes it", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })
		pressSell(2)

		ctx.PanelControls.close()
		ctx.PanelControls.open("FullPen")
		ClientHarness.advance(harness, 1)
		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Sell 480")
		pressSell(2)

		expect(harness.sent).toEqual({})
	end)
end)

describe("FullPenPrompt", function()
	it("lists the arriving beast first and the pen after, each with its sell value", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		expect(Probe.shows(choice(0), "NEW")).toBe(true)
		expect(Probe.shows(choice(0), "Dandy Dozer")).toBe(true)
		expect(Probe.buttonText(choice(0), "SellButton")).toBe("Sell 180")
		expect(Probe.shows(choice(1), "Meadow Snoozer")).toBe(true)
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sell 60")
		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Sell 480")
		expect(Probe.shows(choice(1), "NEW")).toBe(false)
	end)

	it("choosing one twice sends ResolveFullPen with its index, 0 for the arriving one", function()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		for _, index in { 0, 0, 2, 2 } do
			pressSell(index)
			ClientHarness.advance(harness, 1)
		end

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

describe("FullPenPrompt requests", function()
	it("stays open and lets the player try again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "ResolveFullPen", "no_such_beast")
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		pressSell(1)
		ClientHarness.advance(harness, 1)
		pressSell(1)
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Selling…")
		-- Any sale moves the places of the pen: the others wait for this one.
		expect(Probe.isEnabled(choice(2), "SellButton")).toBe(false)
		pressSell(2)
		ClientHarness.advance(harness, 1)
		pressSell(2)
		expect(#harness.sent).toBe(1)
		answer()

		expect(window().Visible).toBe(true)
		expect(ctx.PanelControls.current()).toBe("FullPen")
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sell 60")
		expect(Probe.isEnabled(choice(2), "SellButton")).toBe(true)
	end)
end)

describe("FullPenPrompt while the pen changes", function()
	it("keeps the others waiting when the pen changes before the answer", function()
		Probe.holdAnswer(harness, "ResolveFullPen", "no_such_beast")
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })
		pressSell(1)
		ClientHarness.advance(harness, 1)
		pressSell(1)

		pushState({ pen = { PEN[2], PEN[1] } })
		ClientHarness.advance(harness, 1)
		pressSell(1)
		ClientHarness.advance(harness, 1)
		pressSell(1)

		expect(Probe.buttonText(choice(2), "SellButton")).toBe("Selling…")
		expect(Probe.buttonText(choice(1), "SellButton")).toBe("Sell 480")
		expect(#harness.sent).toBe(1)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		pushState({ pen = PEN, penCapacity = 2, fullPen = ARRIVING })

		pushState({ pen = 0 / 0, fullPen = {} })

		expect(Probe.shows(choice(0), "Dandy Dozer")).toBe(true)
		expect(Probe.shows(choice(2), "Snorehorn")).toBe(true)
		expect(ctx.PanelControls.current()).toBe("FullPen")
	end)
end)
