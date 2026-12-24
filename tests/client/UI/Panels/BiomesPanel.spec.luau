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

local function piece(name: string): GuiObject
	local found = screen.instance:FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected {name}`)
	return found
end

-- Sends the state `values` the way the server would.
local function push(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

local function choose(biome: string)
	Probe.handlers(watch, screen.instance, `{biome}Tile`).activate(nil)
end

local function pressUnlock()
	Probe.handlers(watch, piece("Hero"), "UnlockButton").activate(nil)
end

local function unlockText(): string
	return Probe.buttonText(piece("Hero"), "UnlockButton")
end

-- The view of `within`, a tile or the large one.
local function viewOf(within: string): string
	local portrait = piece(within):FindFirstChild("Portrait", true)
	assert(portrait and portrait:IsA("ImageLabel"), `expected the view of {within}`)
	return portrait.Image
end

describe("BiomesPanel large biome", function()
	it("shows the one that comes next, with its view, its obstacles and its price", function()
		push({ coins = 12500, biomes = { "Meadow" } })

		for _, text in { "Swamp", "Potholes and mud", "40,000 coins", "Need 27,500" } do
			expect({ text, Probe.shows(piece("Hero"), text) }).toEqual({ text, true })
		end
		expect(viewOf("Hero")).toBe(viewOf("SwampTile"))
	end)

	it("goes on to the next one when a biome opens", function()
		push({ coins = 12500, biomes = { "Meadow", "Swamp" } })

		expect(Probe.shows(piece("Hero"), "Canyon")).toBe(true)
		expect(viewOf("Hero")).toBe(viewOf("CanyonTile"))
	end)

	it("shows the last one, open, once all are", function()
		push({ coins = 0, biomes = WorldLayout.biomes() })

		expect(Probe.shows(piece("Hero"), "Volcano")).toBe(true)
		expect(Probe.shows(piece("Hero"), "Open")).toBe(true)
		expect(piece("UnlockButton").Visible).toBe(false)
	end)
end)

describe("BiomesPanel state", function()
	it("shows it is loading before the state arrives", function()
		expect(Probe.shows(screen.instance, "Loading…")).toBe(true)
		expect(Probe.shows(screen.instance, "Swamp")).toBe(false)

		push({ coins = 0, biomes = { "Meadow" } })
		expect(Probe.shows(screen.instance, "Loading…")).toBe(false)
		expect(Probe.shows(screen.instance, "Swamp")).toBe(true)
	end)
end)

describe("BiomesPanel path", function()
	it("has a tile per biome, in order, each with a view of its own", function()
		push({ biomes = { "Meadow" } })
		local left, seen = -math.huge, {}
		for _, name in WorldLayout.biomes() do
			local tile = piece(`{name}Tile`)
			expect(Probe.shows(tile, name)).toBe(true)
			expect(tile.AbsolutePosition.X).toBeGreaterThan(left)
			expect(table.find(seen, viewOf(tile.Name))).toBeNil()
			left = tile.AbsolutePosition.X
			table.insert(seen, viewOf(tile.Name))
		end
	end)

	it("locks the closed ones", function()
		push({ biomes = { "Meadow", "Swamp" } })
		local locked = {}
		for _, name in WorldLayout.biomes() do
			local icon = piece(`{name}Tile`):FindFirstChild("Icon", true)
			locked[name] = icon ~= nil and (icon :: Frame).Visible
		end

		expect(locked).toEqual({
			Meadow = false,
			Swamp = false,
			Canyon = true,
			Frost = true,
			Volcano = true,
		})
	end)
end)

describe("BiomesPanel choice", function()
	it("shows large the one the player presses, and the next one when it opens again", function()
		push({ coins = 40000, biomes = { "Meadow" } })
		choose("Meadow")
		expect(Probe.shows(piece("Hero"), "Open")).toBe(true)
		choose("Frost")
		expect(unlockText()).toBe("Needs Canyon")

		ctx.PanelControls.close()
		ctx.PanelControls.open("Biomes")
		expect(unlockText()).toBe("Unlock")
	end)

	it("answers what comes before one that waits, and asks the server for nothing", function()
		push({ coins = 40000, biomes = { "Meadow" } })
		local show = jest.spyOn(require(UI.Primitives.Toast), "show")
		choose("Frost")
		pressUnlock()

		expect(show.mock.calls).toEqual({ { "Unlock Canyon first!", "bad" } })
		expect(harness.sent).toEqual({})
	end)
end)

describe("BiomesPanel and the balance", function()
	it("fills the price with the balance and invites once the player can pay it", function()
		local Motion = require(UI.Motion)
		local function filled(): number
			local fill = piece("Price"):FindFirstChild("Fill")
			assert(fill and fill:IsA("Frame"), "expected the bar of the price")
			return fill.Size.X.Scale
		end
		push({ coins = 10000, biomes = { "Meadow" } })
		local quarter, resting = filled(), Motion.activeCount()

		push({ coins = 40000 })

		expect(quarter).toBeCloseTo(0.25)
		expect(filled()).toBe(1)
		expect(Motion.activeCount()).toBe(resting + 1)
	end)
end)

describe("BiomesPanel purchase", function()
	it("asks for the biome that shows", function()
		local buy = jest.spyOn(ctx.BiomeControls, "buy").mockImplementation(function() end)
		push({ coins = 40000, biomes = { "Meadow" } })
		pressUnlock()

		expect(buy).toHaveBeenCalledWith("Swamp")
	end)

	it("waits with the button off after a tap and gives it back on a refusal", function()
		local answer = Probe.holdAnswer(harness, "BuyBiome", "server_error")
		push({ coins = 40000, biomes = { "Meadow" } })

		pressUnlock()
		local text, enabled = unlockText(), Probe.isEnabled(piece("Hero"), "UnlockButton")
		answer()

		expect({ text = text, enabled = enabled }).toEqual({
			text = "Unlocking…",
			enabled = false,
		})
		expect(unlockText()).toBe("Unlock")
		expect(Probe.isEnabled(piece("Hero"), "UnlockButton")).toBe(true)
	end)

	it("celebrates the biome bought, which stays in sight", function()
		push({ coins = 40000, biomes = { "Meadow" } })
		local before = piece("MomentGlow").Visible

		ctx.BiomeControls.buy("Swamp")
		push({ coins = 0, biomes = { "Meadow", "Swamp" } })

		expect(before).toBe(false)
		expect(piece("MomentGlow").Visible).toBe(true)
		expect(Probe.shows(piece("Hero"), "Swamp")).toBe(true)
		expect(Probe.shows(piece("Hero"), "Open")).toBe(true)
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
