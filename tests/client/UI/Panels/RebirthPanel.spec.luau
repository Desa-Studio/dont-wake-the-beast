--!strict
-- Tests for RebirthPanel: what the next rebirth asks for, what it takes and what stays (E14).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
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

-- Which bars shake at a press of the button: those of what is missing. No message says it again over
-- the title.
local function blocked(): { string }
	local show = jest.spyOn(require(UI.Primitives.Toast), "show")
	show.mockClear()
	local bars, homes = {}, {}
	for _, name in { "SpeedBar", "CoinsBar" } do
		local bar = screen.instance:FindFirstChild(name, true)
		assert(bar and bar:IsA("Frame"), `expected {name}`)
		-- The shake of a press before this one is over.
		Stage.settle(function()
			return bar.Position.X.Offset
		end, 0)
		bars[name], homes[name] = bar, bar.Position
	end
	pressRebirth()
	expect(#show.mock.calls).toBe(0)
	local shaken = {}
	for _, name in { "SpeedBar", "CoinsBar" } do
		if bars[name].Position ~= homes[name] then
			table.insert(shaken, name)
		end
	end
	return shaken
end

local function rebirthsSent(): number
	local count = 0
	for _, name in ClientHarness.sentNames(harness) do
		count += if name == "Rebirth" then 1 else 0
	end
	return count
end

describe("RebirthPanel requirements", function()
	it("checks off what the player already has", function()
		pushState({ speed = 2500, coins = 5000, rebirths = 0 })
		local function isChecked(name: string): boolean
			local bar = assert(screen.instance:FindFirstChild(name, true), `expected {name}`)
			for _, icon in bar:GetChildren() do
				local image = icon:FindFirstChild("Image")
				if image and image:IsA("ImageLabel") and icon:IsA("Frame") and icon.Visible then
					return image.Image == require(UI.Assets).Icons.Check
				end
			end
			error(`expected an icon in {name}`)
		end

		expect({ isChecked("SpeedBar"), isChecked("CoinsBar") }).toEqual({ true, false })
	end)
end)

describe("RebirthPanel bars", function()
	it("shows both requirements with their progress", function()
		pushState({ speed = 1500, coins = 5000, rebirths = 0 })

		expect(Probe.shows(screen.instance, "Speed 1,500 / 2,000")).toBe(true)
		expect(Probe.shows(screen.instance, "Coins 5,000 / 20K")).toBe(true)
	end)

	it("asks for the whole Speed of the last rebirth, not for one that looks enough", function()
		pushState({ speed = 1240000, coins = 320000000, rebirths = 9 })

		expect(Probe.shows(screen.instance, "Speed 1.24M / 1.25M")).toBe(true)
		expect(blocked()).toEqual({ "SpeedBar" })
	end)

	it("shakes the bar of the coins when they are missing", function()
		pushState({ speed = 2500, coins = 12650, rebirths = 0 })

		-- The button is not dead: it points at what is missing, and asks for no confirmation.
		expect(blocked()).toEqual({ "CoinsBar" })
		expect(Probe.isEnabled(screen.instance, "RebirthButton")).toBe(true)
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(false)
	end)

	it("says what else stands in the way: the Speed, both, a beast in arms", function()
		pushState({ speed = 1500, coins = 30000, rebirths = 0 })
		expect(blocked()).toEqual({ "SpeedBar" })

		pushState({ coins = 5000 })
		expect(blocked()).toEqual({ "SpeedBar", "CoinsBar" })

		local beast = { id = "b1", species = "meadow_common", value = 90, at = 1000, rate = 0 }
		pushState({ speed = 2000, coins = 20000, trip = { beast } })
		expect(Probe.shows(screen.instance, "Drop off your beast first")).toBe(true)
		pressRebirth()
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(false)

		pushState({ trip = {} })
		expect(Probe.shows(screen.instance, "Drop off your beast first")).toBe(false)
		pressRebirth()
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
	end)
end)

describe("RebirthPanel lists", function()
	it("says what is lost and what is kept", function()
		pushState({ speed = 1500, coins = 5000, rebirths = 0 })

		for _, text in
			{
				"Lose",
				"Speed",
				"Coins",
				"Upgrades",
				"Keep",
				"Pen, beasts, carts, biomes, passes",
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

describe("RebirthPanel confirmation with the coins of a biome at hand", function()
	it("says too what they would open, only when it is near", function()
		local two = { goals = 11, rebirths = 1, speed = 9000, biomes = { "Meadow", "Swamp" } }
		pushState(two)
		pushState({ coins = 678800 })
		expect(Probe.shows(screen.instance, "71.2K more opens Canyon!")).toBe(false)
		pressRebirth()
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
		expect(Probe.shows(screen.instance, "71.2K more opens Canyon!")).toBe(true)

		pushState({ coins = 800000 })
		expect(Probe.shows(screen.instance, "You can open Canyon first!")).toBe(true)
		pushState({ coins = 200000 })
		expect(Probe.shows(screen.instance, "You can open Canyon first!")).toBe(false)
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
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
		ClientHarness.advance(harness, 1)
		pressRebirth()
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(false)
		expect(rebirthsSent()).toBe(0)

		pushState({ speed = 2000 })
		pressRebirth()
		expect(Probe.shows(screen.instance, CONFIRM)).toBe(true)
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
	it("sends one request for a double tap", function()
		Probe.holdAnswer(harness, "Rebirth", "needs_coins")
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })

		for _ = 1, 6 do
			ClientHarness.advance(harness, 1)
			pressRebirth()
		end

		expect(rebirthsSent()).toBe(1)
	end)
end)

describe("RebirthPanel answers", function()
	it("says nothing at the second tap of the press that did the rebirth", function()
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })
		local function shaken(): boolean
			local bar = screen.instance:FindFirstChild("CoinsBar", true)
			assert(bar and bar:IsA("Frame"), "expected the bar of the coins")
			return bar.Position.X.Offset ~= 0
		end
		pressRebirth()
		ClientHarness.advance(harness, 1)
		pressRebirth()
		pushState({ speed = 0, coins = 0, rebirths = 1 })

		ClientHarness.advance(harness, 0.2)
		pressRebirth()
		expect(shaken()).toBe(false)
		ClientHarness.advance(harness, 0.2)
		pressRebirth()
		expect(shaken()).toBe(true)
	end)

	it("lets the player try again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "Rebirth", "needs_coins")
		pushState({ speed = 2500, coins = 30000, rebirths = 0 })
		local function confirm()
			for _ = 1, 2 do
				ClientHarness.advance(harness, 1)
				pressRebirth()
			end
		end

		confirm()
		expect(Probe.isEnabled(screen.instance, "RebirthButton")).toBe(false)
		expect(Probe.buttonText(screen.instance, "RebirthButton")).toBe("Rebirthing…")
		answer()

		expect(Probe.isEnabled(screen.instance, "RebirthButton")).toBe(true)
		expect(Probe.buttonText(screen.instance, "RebirthButton")).toBe("Rebirth")
		confirm()
		expect(rebirthsSent()).toBe(2)
	end)
end)

describe("RebirthPanel closed", function()
	it("forgets an armed confirmation when it closes", function()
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
	it("promises the pajamas of the first rebirth, and only of that one", function()
		pushState({ speed = 0, coins = 0, rebirths = 0 })
		local reward = screen.instance:FindFirstChild("PajamasReward", true) :: GuiObject
		expect(reward.Visible).toBe(true)
		expect(Probe.shows(screen.instance, "+ Pajamas")).toBe(true)

		pushState({ speed = 0, coins = 0, rebirths = 1 })
		ctx.PanelControls.open("Rebirth")
		expect(reward.Visible).toBe(false)
	end)

	it("names the cart of the second rebirth as its reward", function()
		pushState({ speed = 100, coins = 100, rebirths = 0 })
		local firstHasCart = Probe.shows(screen.instance, "+ Cart")

		pushState({ rebirths = 1 })
		ctx.PanelControls.open("Rebirth")

		expect(firstHasCart).toBe(false)
		expect(Probe.shows(screen.instance, "Lv 2")).toBe(true)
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

describe("RebirthPanel state", function()
	it("shows it is loading before the state arrives", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)
		expect(Probe.shows(screen.instance, "Lose")).toBe(false)

		pushState({ speed = 0, coins = 0, rebirths = 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(Probe.shows(screen.instance, "Lose")).toBe(true)
	end)

	it("ignores a broken state", function()
		Probe.muteLog()
		pushState({ speed = 0 / 0, coins = {}, rebirths = 0 / 0 })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)

		pushState({ speed = 1500, coins = 5000, rebirths = 0 })
		pushState({ speed = {}, coins = 0 / 0, rebirths = 1.5 })
		expect(Probe.shows(screen.instance, "Speed 1,500 / 2,000")).toBe(true)
		expect(Probe.shows(screen.instance, "Coins 5,000 / 20K")).toBe(true)
	end)
end)
