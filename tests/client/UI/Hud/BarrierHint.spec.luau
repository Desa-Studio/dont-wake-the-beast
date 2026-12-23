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
local HINT = "Unlock Swamp for 40,000 coins"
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

local function isShown(): boolean
	local root = screen.instance
	return root:IsA("GuiObject") and root.Visible and Probe.shows(root, HINT)
end

describe("BarrierHint", function()
	it("shows the price of a closed biome near its gate and nothing once open", function()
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

	it("folds to a tile with the price on a phone", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.BarrierHint).build(layer, ctx)
		stand(shortOfSwamp(20))

		expect(Probe.buttonText(screen.instance, "HintButton")).toBe("40,000")
	end)

	it("opens the biomes panel when pressed", function()
		stand(shortOfSwamp(20))

		Probe.handlers(watch, screen.instance, "HintButton").activate(nil)

		expect(ctx.PanelControls.current()).toBe("Biomes")
	end)

	it("lets go of its pulse when the screen closes", function()
		local Motion = require(UI.Motion)
		stand(shortOfSwamp(20))
		local pulsing = Motion.activeCount()

		screen.destroy()

		expect(pulsing).toBe(1)
		expect(Motion.activeCount()).toBe(0)
	end)
end)
