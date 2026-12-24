--!strict
-- Tests for CalmButton beside a giant that wakes up (spec 007, G1): the same button, without a charge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local GiantSteps = require(ReplicatedStorage.Tests.client.GiantSteps)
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
local stage: ScreenGui
local screen: ClientContext.ScreenHandle
local root: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	local ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.CalmButton).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

describe("CalmButton beside a giant", function()
	it("shows there without a charge, and nowhere else", function()
		GiantSteps.push(harness, nil, { calmCharges = 0 })
		ClientHarness.check(harness)
		expect(root.Visible).toBe(false)

		harness.ownPosition = GiantSteps.light()
		ClientHarness.check(harness)
		expect(root.Visible).toBe(true)
		expect(Probe.buttonText(root, "Button")).toBe("Calm it!")
		expect(Probe.isEnabled(root, "Button")).toBe(true)
	end)

	it("fills its bar up to the seconds that are paid while the player calms it", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness, {
			calming = true,
			helped = 1.5,
			bar = { value = 2, at = 1000, rate = 1 },
		})
		ClientHarness.advance(harness, 1)
		expect(Probe.buttonText(root, "Button")).toBe("Shhh...")
		local bar = root:FindFirstChild("ProgressBar") :: Frame
		expect(bar.Visible).toBe(true)
		expect((bar:FindFirstChild("Fill") :: Frame).Size.X.Scale).toBeCloseTo(0.5)
	end)

	it("goes back to the beast that the player picks up", function()
		harness.ownPosition = GiantSteps.light()
		GiantSteps.push(harness)
		local bar = { id = "b", species = "meadow_common", value = 60, at = 1000, rate = 2 }
		GiantSteps.push(harness, nil, { trip = { bar }, calmCharges = 2 })
		expect(Probe.buttonText(root, "Button")).toBe("Calm x2")
	end)
end)
