--!strict
-- Tests for RebirthPanel: what the next rebirth asks for, what it takes and what stays (E14).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local Result = require(ReplicatedStorage.Shared.Types.Result)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Probe = require(ReplicatedStorage.Tests.client.UI.Panels.Probe)
local Stage = require(ReplicatedStorage.Tests.client.UI.Stage)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

local UI = StarterPlayer.StarterPlayerScripts.Client.UI
local CONFIRM = "Sure? All your coins will be gone, bought ones too."
-- What a screen of 568 x 320 leaves for the column of the button, in pixels of the reference
-- screen, as measured in Studio.
local PHONE_COLUMN = UDim2.fromOffset(325, 189)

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
	screen = require(UI.Panels.RebirthPanel).build(stage, ctx)
	ctx.PanelControls.open("Rebirth")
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

local function pressRebirth()
	Probe.handlers(watch, screen.instance, "RebirthButton").activate(nil)
end

local function rebirthsSent(): number
	local count = 0
	for _, name in ClientHarness.sentNames(harness) do
		count += if name == "Rebirth" then 1 else 0
	end
	return count
end

-- Whether the piece named `name` is whole between the top and the bottom of `column`.
local function isInside(column: Frame, name: string): boolean
	local piece = column:FindFirstChild(name, true)
	assert(piece and piece:IsA("GuiObject"), `expected {name} in the column`)
	local top = piece.AbsolutePosition.Y - column.AbsolutePosition.Y
	return top >= 0 and top + piece.AbsoluteSize.Y <= column.AbsoluteSize.Y
end

describe("RebirthPanel on a phone", function()
	it("scrolls down to the last thing that is kept", function()
		pushState({ speed = 1500, coins = 5000, rebirths = 0 })
		local column = assert(screen.instance:FindFirstChild("Lists", true), "expected the column")
		assert(column:IsA("Frame"), "expected a frame")
		-- What a screen of 667 x 375 leaves for the column.
		column.Size = UDim2.fromOffset(219, 207)
		task.wait()

		local list = column:FindFirstChildWhichIsA("ScrollingFrame")
		assert(list, "expected the column to scroll")
		local lowest = 0
		for _, piece in list:GetChildren() do
			if piece:IsA("GuiObject") then
				local bottom = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
				lowest = math.max(lowest, bottom - list.AbsolutePosition.Y)
			end
		end
		expect(lowest).toBeGreaterThan(list.AbsoluteSize.Y)
		expect(list.AbsoluteCanvasSize.Y).toBeGreaterThanOrEqual(lowest)
	end)

	it("keeps the whole Confirm button on screen for a rebirth that gives a cart", function()
		pushState({ speed = 10000, coins = 1000000, rebirths = 1 })
		local column = assert(screen.instance:FindFirstChild("Requirements", true), "no column")
		assert(column:IsA("Frame"), "expected a frame")
		column.Size = PHONE_COLUMN
		task.wait()
		expect(isInside(column, "RebirthButton")).toBe(true)

		pressRebirth()
		task.wait()

		expect(isInside(column, "RebirthButton")).toBe(true)
		expect(Probe.buttonText(screen.instance, "RebirthButton")).toBe("Confirm")
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
		expect(Probe.outside(column)).toEqual({})
	end)
end)

describe("RebirthPanel requirements", function()
	it("shows both requirements with their progress", function()
		pushState({ speed = 1500, coins = 5000, rebirths = 0 })

		expect(Probe.shows(screen.instance, "Speed 1,500 / 2,000")).toBe(true)
		expect(Probe.shows(screen.instance, "Coins 5,000 / 20,000")).toBe(true)
		expect(Probe.shows(screen.instance, "Treadmill level 1")).toBe(true)
	end)

	it("keeps what is lost and what is kept inside its column", function()
		pushState({ speed = 1500, coins = 5000, rebirths = 0 })

		local column = assert(screen.instance:FindFirstChild("Lists", true), "expected the column")
		expect(Probe.outside(column)).toEqual({})
	end)

	it("lists what is lost and what is kept", function()
		pushState({ speed = 1500, coins = 5000, rebirths = 0 })

		for _, text in
			{
				"You lose",
				"Speed",
				"Coins (bought ones too)",
				"Coins on your pen",
				"Upgrades (not Pen)",
				"You keep",
				"Beasts",
				"Pen space",
				"Carts",
				"Biomes",
				"Passes",
			}
		do
			expect({ text = text, shown = Probe.shows(screen.instance, text) }).toEqual({
				text = text,
				shown = true,
			})
		end
	end)
end)

describe("RebirthPanel confirmation", function()
	it("asks for a second press that warns about every coin, bought ones too (E14)", function()
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })
		local before = Probe.shows(screen.instance, CONFIRM)

		pressRebirth()
		local warned = Probe.shows(screen.instance, CONFIRM)
		local sentAfterOne = rebirthsSent()
		ClientHarness.advance(harness, 1)
		pressRebirth()

		expect(before).toBe(false)
		expect(warned).toBe(true)
		expect(sentAfterOne).toBe(0)
		expect(rebirthsSent()).toBe(1)
	end)
end)

describe("RebirthPanel confirmation that waits", function()
	it("takes a double tap for one press, and still rebirths at the next one", function()
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })

		pressRebirth()
		ClientHarness.advance(harness, 0.2)
		pressRebirth()
		local sentAfterTap = rebirthsSent()
		local warned = Probe.shows(screen.instance, CONFIRM)
		ClientHarness.advance(harness, 0.2)
		pressRebirth()

		expect(sentAfterTap).toBe(0)
		expect(warned).toBe(true)
		expect(rebirthsSent()).toBe(1)
	end)

	it("never warns nor asks while a requirement is missing", function()
		pushState({ speed = 1500, coins = 30000, rebirths = 0 })

		pressRebirth()
		local enabled = Probe.isEnabled(screen.instance, "RebirthButton")
		local warned = Probe.shows(screen.instance, CONFIRM)
		pushState({ speed = 2000 })

		expect(enabled).toBe(false)
		expect(warned).toBe(false)
		expect(rebirthsSent()).toBe(0)
		expect(Probe.isEnabled(screen.instance, "RebirthButton")).toBe(true)
	end)

	it("lets the confirmation run out after ConfirmSeconds", function()
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })

		pressRebirth()
		ClientHarness.advance(harness, require(UI.Theme).Panels.ConfirmSeconds + 0.1)
		local expired = Probe.shows(screen.instance, CONFIRM)
		pressRebirth()

		expect(expired).toBe(false)
		expect(rebirthsSent()).toBe(0)
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
	end)
end)

describe("RebirthPanel robustness", function()
	it("keeps the double-press lock after a refusal", function()
		local released = false
		harness.answers.Rebirth = function()
			while not released do
				task.wait()
			end
			return Result.fail("needs_coins")
		end
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })
		-- Two confirmed rebirths while the first one waits for its answer.
		local function confirmTwice()
			for _ = 1, 4 do
				ClientHarness.advance(harness, 1)
				pressRebirth()
			end
		end

		confirmTwice()
		local firstRound = rebirthsSent()
		released = true
		task.wait()
		task.wait()
		released = false
		confirmTwice()
		local secondRound = rebirthsSent()
		released = true

		expect(firstRound).toBe(1)
		expect(secondRound).toBe(2)
	end)

	it("forgets the confirmation when the panel closes", function()
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })

		pressRebirth()
		ctx.PanelControls.close()
		ctx.PanelControls.open("Rebirth")
		local warned = Probe.shows(screen.instance, CONFIRM)
		pressRebirth()

		expect(warned).toBe(false)
		expect(rebirthsSent()).toBe(0)
	end)
end)

describe("RebirthPanel rewards", function()
	it("names the cart of the second rebirth as its reward", function()
		pushState({ speed = 100, coins = 100, rebirths = 0 })
		local firstHasCart = Probe.shows(screen.instance, "+ Cart")

		pushState({ rebirths = 1 })

		expect(firstHasCart).toBe(false)
		expect(Probe.shows(screen.instance, "Treadmill level 2")).toBe(true)
		expect(Probe.shows(screen.instance, "+ Cart")).toBe(true)
		expect(Probe.shows(screen.instance, "Speed 100 / 9,000")).toBe(true)
	end)

	it("says max rebirths and disables the button after the last one", function()
		pushState({ speed = 100, coins = 100, rebirths = #Rebirth.Steps })

		expect(Probe.shows(screen.instance, "Max rebirths reached!")).toBe(true)
		expect(Probe.isEnabled(screen.instance, "RebirthButton")).toBe(false)
		pressRebirth()
		pressRebirth()
		expect(rebirthsSent()).toBe(0)
	end)
end)
