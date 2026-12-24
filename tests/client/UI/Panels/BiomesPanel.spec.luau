--!strict
-- Tests for BiomesPanel: which biomes are open, what each costs and what each holds (decision D78).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Biomes = require(ReplicatedStorage.Shared.Config.Biomes)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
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
	screen = require(UI.Panels.BiomesPanel).build(stage, ctx)
	ctx.PanelControls.open("Biomes")
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- The card of `biome` in the panel.
local function card(biome: string): Frame
	local found = screen.instance:FindFirstChild(`{biome}Card`, true)
	assert(found and found:IsA("Frame"), `expected the card of {biome}`)
	return found
end

describe("BiomesPanel cards", function()
	it(
		"lists every biome of WorldLayout.biomes() in order with open, price or needs previous",
		function()
			local buy = jest.spyOn(ctx.BiomeControls, "buy").mockImplementation(function() end)
			local orders = {}
			for index, name in WorldLayout.biomes() do
				orders[name] = card(name).LayoutOrder == index and Probe.shows(card(name), name)
			end

			Probe.handlers(watch, card("Swamp"), "UnlockButton").activate(nil)

			for _, name in WorldLayout.biomes() do
				expect({ name = name, inOrder = orders[name] }).toEqual({
					name = name,
					inOrder = true,
				})
			end
			expect(Probe.shows(card("Meadow"), "Open")).toBe(true)
			expect(Probe.buttonText(card("Swamp"), "UnlockButton")).toBe("Need 40,000")
			expect(Probe.buttonText(card("Canyon"), "UnlockButton")).toBe("Needs Swamp")
			expect(Probe.shows(card("Swamp"), "40,000 coins")).toBe(true)
			expect(Probe.shows(card("Swamp"), "Open")).toBe(false)
			expect(buy).toHaveBeenCalledWith("Swamp")
		end
	)

	it("shows on each card a view of its biome, a different one each", function()
		local seen: { [string]: string } = {}
		for _, name in WorldLayout.biomes() do
			local portrait = card(name):FindFirstChild("Portrait", true)
			assert(portrait and portrait:IsA("ImageLabel"), `expected the view of {name}`)
			expect({ name, seen[portrait.Image] }).toEqual({ name })
			seen[portrait.Image] = name
		end
	end)

	it("follows the open biomes when they change", function()
		jest.spyOn(ctx.BiomeControls, "isOpen").mockImplementation(function(biome: string)
			return biome == "Meadow" or biome == "Swamp"
		end)

		ctx.BiomeControls.Changed:Fire()

		expect(Probe.shows(card("Swamp"), "Open")).toBe(true)
		expect(Probe.shows(card("Swamp"), "40,000 coins")).toBe(false)
	end)
end)

describe("BiomesPanel and the balance", function()
	it("fills the price with the balance and invites once the player can pay it", function()
		local Motion = require(UI.Motion)
		local listener = assert(harness.stateListener, "expected ClientState to be listening")
		local function filled(): number
			local bar = card("Swamp"):FindFirstChild("Price", true)
			local fill = bar and bar:FindFirstChild("Fill")
			assert(fill and fill:IsA("Frame"), "expected the bar of the price")
			return fill.Size.X.Scale
		end
		listener({ values = { coins = 10000 }, cleared = {} })
		local quarter, resting = filled(), Motion.activeCount()

		listener({ values = { coins = 40000 }, cleared = {} })

		expect(quarter).toBeCloseTo(0.25)
		expect(filled()).toBe(1)
		expect(Motion.activeCount()).toBe(resting + 1)
	end)
end)

-- Sends the state `values` the way the server would.
local function push(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

describe("BiomesPanel purchase", function()
	it("says how many coins are missing before the player taps", function()
		push({ coins = 12500 })
		local short = Probe.buttonText(card("Swamp"), "UnlockButton")
		push({ coins = 40000 })

		expect(short).toBe("Need 27,500")
		expect(Probe.buttonText(card("Swamp"), "UnlockButton")).toBe("Unlock")
	end)

	it("waits with the button off after a tap and gives it back on a refusal", function()
		local answer: ((result: unknown) -> ())? = nil
		harness.answers.BuyBiome = function(): unknown
			local waiting = coroutine.running()
			answer = function(result: unknown)
				task.spawn(waiting, result)
			end
			return coroutine.yield()
		end
		push({ coins = 40000 })

		Probe.handlers(watch, card("Swamp"), "UnlockButton").activate(nil)
		local text = Probe.buttonText(card("Swamp"), "UnlockButton")
		local enabled = Probe.isEnabled(card("Swamp"), "UnlockButton")
		assert(answer, "expected the request")({ ok = false, code = "server_error" })

		expect({ text = text, enabled = enabled }).toEqual({
			text = "Unlocking...",
			enabled = false,
		})
		expect(Probe.buttonText(card("Swamp"), "UnlockButton")).toBe("Unlock")
		expect(Probe.isEnabled(card("Swamp"), "UnlockButton")).toBe(true)
	end)
end)

describe("BiomesPanel once a biome is bought", function()
	it("celebrates on the card of the biome bought, and on no other", function()
		local function glows(biome: string): boolean
			local glow = card(biome):FindFirstChild("MomentGlow")
			assert(glow and glow:IsA("Frame"), `expected the glow of {biome}`)
			return glow.Visible
		end
		push({ coins = 40000, biomes = { "Meadow" } })
		local before = glows("Swamp")

		ctx.BiomeControls.buy("Swamp")
		push({ coins = 0, biomes = { "Meadow", "Swamp" } })

		expect(before).toBe(false)
		expect(glows("Swamp")).toBe(true)
		expect(glows("Canyon")).toBe(false)
		expect(Probe.shows(card("Swamp"), "Open")).toBe(true)
		expect(Probe.buttonText(card("Canyon"), "UnlockButton")).toBe("Need 750,000")
	end)
end)

describe("BiomesPanel on a phone", function()
	it("opens on the first closed card, where only two cards fit", function()
		screen.destroy()
		ctx.PanelControls.close()
		local phone = Instance.new("Frame")
		phone.Size = UDim2.fromOffset(700, 380)
		phone.Parent = stage
		screen = require(UI.Panels.BiomesPanel).build(phone, ctx)
		push({ biomes = { "Meadow", "Swamp" } })
		local list = assert(screen.instance:FindFirstChild("Cards", true), "expected the list")
		assert(list:IsA("ScrollingFrame"), "expected the list to scroll")
		local function isWhole(biome: string): boolean
			local top = card(biome).AbsolutePosition.Y - list.AbsolutePosition.Y
			local bottom = top + card(biome).AbsoluteSize.Y
			return top >= 0 and bottom <= list.AbsoluteWindowSize.Y
		end

		ctx.PanelControls.open("Biomes")

		expect(Stage.waitFor(function()
			return isWhole("Canyon")
		end)).toBe(true)
		expect(isWhole("Meadow")).toBe(false)
	end)
end)

describe("BiomesPanel words", function()
	it("asks for the biome before a closed one", function()
		local BiomesPanel = require(UI.Panels.BiomesPanel)
		local order = { "Meadow", "Swamp", "Canyon" }
		local function onlyMeadow(biome: string): boolean
			return biome == "Meadow"
		end

		expect(BiomesPanel.offerOf(order, 1, onlyMeadow)).toBe("open")
		expect(BiomesPanel.offerOf(order, 2, onlyMeadow)).toBe("unlock")
		expect(BiomesPanel.offerOf(order, 3, onlyMeadow)).toBe("needs")
	end)

	it("names the obstacles of a biome from its config", function()
		local BiomesPanel = require(UI.Panels.BiomesPanel)
		local meadow = Biomes.Meadow
		local mud = { Count = 1, From = 0, To = 1, Width = 1, Depth = 1 }
		local rocks = { Count = 1, From = 0, To = 1, MinSize = 1, MaxSize = 2, Height = 1 }
		local wild = { Count = 1, From = 0, To = 1, Species = "x", Length = 1, Seconds = 1 }
		-- Reason: copies of a frozen config, written to give them the hazards of the later biomes.
		local swamp = table.clone(meadow) :: any
		swamp.Mud = mud
		-- Reason: as above.
		local canyon = table.clone(swamp) :: any
		canyon.Rocks, canyon.Wild = rocks, wild

		expect(BiomesPanel.obstaclesOf(meadow)).toBe("Potholes")
		expect(BiomesPanel.obstaclesOf(swamp)).toBe("Potholes and mud")
		expect(BiomesPanel.obstaclesOf(canyon)).toBe("Potholes, mud, rocks and charging beasts")
	end)
end)
