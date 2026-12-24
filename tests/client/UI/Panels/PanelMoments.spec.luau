--!strict
-- Tests for the moments of the windows of the pen, the rebirth and the biomes: their cards come in when
-- they open, what is refused shakes and what the player gets shines. Those of the upgrades are in
-- UpgradesPanel.spec.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local Rebirth = require(ReplicatedStorage.Shared.Config.Rebirth)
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
table.freeze(PEN)
local LEVELS = { Pen = 0, Feeder = 0, CalmKit = 0, SoftGrip = 0, Cage = 0, Suspension = 0 }
table.freeze(LEVELS)

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext
local stage: ScreenGui
local screen: ClientContext.ScreenHandle?
local watch: Probe.Watch

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	watch = Probe.watch()
end)

afterEach(function()
	if screen then
		screen.destroy()
	end
	screen = nil
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown })
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = values, cleared = {} })
end

-- Builds the window `panel`, opens it and sends it `values`.
local function open(panel: ClientContext.PanelName, values: { [string]: unknown })
	local builds: { [string]: (Instance, ClientContext.ClientContext) -> ClientContext.ScreenHandle } =
		{
			Upgrades = require(UI.Panels.UpgradesPanel).build,
			Pen = require(UI.Panels.PenPanel).build,
			Rebirth = require(UI.Panels.RebirthPanel).build,
			Biomes = require(UI.Panels.BiomesPanel).build,
		}
	screen = builds[panel](stage, ctx)
	push(values)
	ctx.PanelControls.open(panel)
end

local function piece(name: string): GuiObject
	local found = assert(screen, "no window").instance:FindFirstChild(name, true)
	assert(found and found:IsA("GuiObject"), `expected {name}`)
	return found
end

-- What is drawn of the card `name`, which is what moves.
local function faceOf(name: string): Frame
	local face = piece(name):FindFirstChild("Face")
	assert(face and face:IsA("Frame"), `expected the face of {name}`)
	return face
end

local function shines(within: GuiObject): boolean
	local glow = within:FindFirstChild("MomentGlow", true)
	assert(glow and glow:IsA("Frame"), `expected the glow of {within.Name}`)
	return glow.Visible
end

-- Presses the button `name` of `within` twice, apart enough to confirm.
local function confirm(within: string, name: string)
	for _ = 1, 2 do
		Probe.handlers(watch, piece(within), name).activate(nil)
		ClientHarness.advance(harness, 0.5)
	end
end

describe("The cards of a window", function()
	it("come in, small first, each time it opens", function()
		local cards = {
			Upgrades = { card = "PenCard", values = { upgrades = LEVELS, coins = 0 } },
			Pen = { card = "Beast1", values = { pen = PEN, penCapacity = 10 } },
			Rebirth = { card = "Upcoming", values = { speed = 0, coins = 0, rebirths = 0 } },
			Biomes = { card = "Hero", values = { coins = 0, biomes = { "Meadow" } } },
		}
		-- Reason: the keys are names of panels, which a dictionary types as strings.
		for panel, case in cards :: any do
			open(panel, case.values)
			for _ = 1, 2 do
				local name = case.card
				local pop = piece(name):FindFirstChild("Pop", true)
				assert(pop and pop:IsA("UIScale"), `{name} does not come in`)
				expect(pop.Scale).toBeLessThan(1)
				expect(Stage.settle(function()
					return pop.Scale
				end, 1)).toBeCloseTo(1)
				ctx.PanelControls.close()
				ctx.PanelControls.open(panel)
			end
			ctx.PanelControls.close()
			assert(screen, "no window").destroy()
			screen = nil
		end
	end)
end)

describe("What is refused", function()
	it("shakes the card of the beast that was not sold", function()
		local answer = Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		open("Pen", { pen = PEN, penCapacity = 10 })
		confirm("Beast2", "SellButton")
		local still = faceOf("Beast2").Position.X.Offset
		answer()

		expect(still).toBe(0)
		expect(faceOf("Beast2").Position.X.Offset).never.toBe(0)
		expect(faceOf("Beast1").Position.X.Offset).toBe(0)
	end)

	it("shakes the treadmill of a rebirth that was not done", function()
		local answer = Probe.holdAnswer(harness, "Rebirth", "needs_coins")
		open("Rebirth", { speed = 2500, coins = 30000, rebirths = 0 })
		confirm("Bottom", "RebirthButton")
		local still = faceOf("Upcoming").Position.X.Offset
		answer()

		expect(still).toBe(0)
		expect(faceOf("Upcoming").Position.X.Offset).never.toBe(0)
	end)

	it("shakes the biome that was not opened", function()
		local answer = Probe.holdAnswer(harness, "BuyBiome", "server_error")
		open("Biomes", { coins = 40000, biomes = { "Meadow" } })
		Probe.handlers(watch, piece("Hero"), "UnlockButton").activate(nil)
		local still = faceOf("Hero").Position.X.Offset
		answer()

		expect(still).toBe(0)
		expect(faceOf("Hero").Position.X.Offset).never.toBe(0)
	end)
end)

describe("What the player gets", function()
	it("shines on the count of the pen when a beast is sold, not when one arrives", function()
		open("Pen", { pen = PEN, penCapacity = 10 })
		push({ pen = { PEN[1], PEN[2], PEN[2] } })
		local before = shines(piece("Count"))
		push({ pen = { PEN[1], PEN[2] } })

		expect(before).toBe(false)
		expect(shines(piece("Count"))).toBe(true)
	end)

	it("shines on the treadmill that a rebirth gave, also after the last one", function()
		local last = #Rebirth.Steps
		open("Rebirth", { speed = 0, coins = 0, rebirths = last - 2 })
		local before = shines(piece("Now"))
		push({ rebirths = last - 1 })
		local given = shines(piece("Now"))
		push({ rebirths = last })

		expect({ before, given }).toEqual({ false, true })
		expect(shines(piece("Max"))).toBe(true)
	end)
end)

-- A window closes when the player steps out of its stand, also with a request on its way.
describe("A window closed before its answer", function()
	it("has the sale ready again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "SellBeast", "no_such_beast")
		open("Pen", { pen = PEN, penCapacity = 10 })
		confirm("Beast2", "SellButton")
		ctx.PanelControls.close()
		answer()
		ctx.PanelControls.open("Pen")

		for _, name in { "Beast1", "Beast2" } do
			expect(Probe.isEnabled(piece(name), "SellButton")).toBe(true)
		end
		expect(Probe.buttonText(piece("Beast2"), "SellButton")).toBe("Sell 480")
	end)

	it("still waits when it opens again before the answer", function()
		local answer = Probe.holdAnswer(harness, "Rebirth", "needs_coins")
		open("Rebirth", { speed = 2500, coins = 30000, rebirths = 0 })
		confirm("Bottom", "RebirthButton")
		ctx.PanelControls.close()
		ctx.PanelControls.open("Rebirth")
		local waiting = Probe.buttonText(piece("Bottom"), "RebirthButton")
		answer()

		expect(waiting).toBe("Rebirthing…")
		expect(Probe.buttonText(piece("Bottom"), "RebirthButton")).toBe("Rebirth")
		expect(Probe.isEnabled(piece("Bottom"), "RebirthButton")).toBe(true)
	end)
end)

describe("A window opened again after its answer", function()
	it("celebrates when it opens again the rebirth that came while it was closed", function()
		open("Rebirth", { speed = 2500, coins = 30000, rebirths = 0 })
		ctx.PanelControls.close()
		push({ speed = 0, coins = 0, rebirths = 1 })
		local hidden = shines(piece("Now"))
		ctx.PanelControls.open("Rebirth")

		expect(hidden).toBe(false)
		expect(shines(piece("Now"))).toBe(true)
	end)

	it("offers the biome again after a refusal", function()
		local answer = Probe.holdAnswer(harness, "BuyBiome", "server_error")
		open("Biomes", { coins = 40000, biomes = { "Meadow" } })
		Probe.handlers(watch, piece("Hero"), "UnlockButton").activate(nil)
		ctx.PanelControls.close()
		answer()
		ctx.PanelControls.open("Biomes")

		expect(Probe.buttonText(piece("Hero"), "UnlockButton")).toBe("Unlock")
		expect(Probe.isEnabled(piece("Hero"), "UnlockButton")).toBe(true)
	end)
end)
