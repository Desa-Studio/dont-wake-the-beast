--!strict
-- Tests for BarrierHint: the price of the biome behind the barrier the player walks up to
-- (decision D78).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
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
local HINT = "Unlock Swamp: 40,000"
local PRICE = 40000
-- More than the HUD waits between two looks at where the character stands.
local LOOK = 0.3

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
	screen = require(UI.Hud.BarrierHint).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

-- A spot in the middle of the strip, `studs` short of the near face of the gate of Swamp.
local function shortOfSwamp(studs: number): Vector3
	local gate = WorldLayout.gate("Swamp")
	return Vector3.new(0, 3, gate.center.z + gate.size.z / 2 + studs)
end

local function stand(position: Vector3)
	harness.ownPosition = position
	ClientHarness.advance(harness, LOOK)
end

local function has(coins: number, biomes: { string }?)
	local listener = assert(harness.stateListener, "expected ClientState to be listening")
	listener({ values = { coins = coins, biomes = biomes or { "Meadow" } }, cleared = {} })
end

local function isShown(): boolean
	local root = screen.instance
	return root:IsA("GuiObject") and root.Visible and Probe.shows(root, HINT)
end

describe("BarrierHint", function()
	it("shows the price of a closed biome near its gate and nothing once open", function()
		has(PRICE)
		stand(shortOfSwamp(60))
		local far = isShown()
		stand(shortOfSwamp(20))
		local near = isShown()

		jest.spyOn(ctx.BiomeControls, "isOpen").mockImplementation(function(biome: string)
			return biome == "Meadow" or biome == "Swamp"
		end)
		ctx.BiomeControls.Changed:Fire()

		expect(far).toBe(false)
		expect(near).toBe(true)
		expect(isShown()).toBe(false)
	end)

	it("opens the biomes panel when pressed", function()
		stand(shortOfSwamp(20))

		Probe.handlers(watch, screen.instance, "HintButton").activate(nil)

		expect(ctx.PanelControls.current()).toBe("Biomes")
	end)

	it("lets go of its pulse when the screen closes", function()
		local Motion = require(UI.Motion)
		has(PRICE)
		stand(shortOfSwamp(20))
		local pulsing = Motion.activeCount()

		screen.destroy()

		expect(pulsing).toBe(1)
		expect(Motion.activeCount()).toBe(0)
	end)
end)

describe("BarrierHint on a phone, which has no counter of coins out there", function()
	it("folds to a tile that says what the player has of the price, until they have it", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.BarrierHint).build(layer, ctx)
		has(12000)
		stand(shortOfSwamp(20))
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("12K/40K")

		has(PRICE)
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("40,000")
	end)
end)

describe("BarrierHint of a biome the player cannot open yet", function()
	it("says how many coins are missing, and pulses only once none is", function()
		local Motion = require(UI.Motion)
		has(1200)
		stand(shortOfSwamp(20))
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("Swamp: 38,800 to go")
		expect(Motion.activeCount()).toBe(0)

		has(PRICE)
		expect(isShown()).toBe(true)
		expect(Motion.activeCount()).toBe(1)
	end)

	it("says which biome goes before, however rich the player is", function()
		local gate = WorldLayout.gate("Canyon")
		has(5000000)
		stand(Vector3.new(0, 3, gate.center.z + gate.size.z / 2 + 20))
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("Unlock Swamp first")
		expect(require(UI.Motion).activeCount()).toBe(0)

		has(5000000, { "Meadow", "Swamp" })
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("Unlock Canyon: 750,000")
	end)

	it("shortens a price of millions, which the button has no room for", function()
		local gate = WorldLayout.gate("Volcano")
		has(500, { "Meadow", "Swamp", "Canyon", "Frost" })
		stand(Vector3.new(0, 3, gate.center.z + gate.size.z / 2 + 20))
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("Volcano: 32M to go")

		has(32000000, { "Meadow", "Swamp", "Canyon", "Frost" })
		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("Unlock Volcano: 32M")
	end)
end)
