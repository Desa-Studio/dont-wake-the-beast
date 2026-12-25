--!strict
-- Tests for RebirthMeter (spec 006): how much of the next rebirth the player has, always in
-- sight but on a phone, which has it at home (spec 011, AA).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)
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
local root: Frame

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
	stage = Stage.mount()
	screen = require(UI.Hud.RebirthMeter).build(stage, ctx)
	root = screen.instance :: Frame
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function push(values: { [string]: unknown })
	ShopSteps.pushRaw(harness, values)
end

describe("RebirthMeter", function()
	it("comes with the end of the tutorial", function()
		push({ speed = 500, coins = 10000 })
		expect(root.Visible).toBe(false)
		push({ goals = 0 })
		expect(root.Visible).toBe(true)
		expect(Probe.shows(root, "Rebirth 25%")).toBe(true)
	end)

	it("says the worse of the two parts, and falls as coins are spent", function()
		push({ goals = 0, speed = 1000, coins = 20000 })
		expect(Probe.shows(root, "Rebirth 50%")).toBe(true)
		push({ speed = 2000, coins = 5000 })
		expect(Probe.shows(root, "Rebirth 25%")).toBe(true)
	end)

	it("never rounds up to what is not there yet", function()
		push({ goals = 0, speed = 1999.9, coins = 20000 })
		expect(Probe.shows(root, "Rebirth 99%")).toBe(true)
		-- A share that has no exact number keeps its own percent.
		push({ speed = 580, coins = 20000 })
		expect(Probe.shows(root, "Rebirth 29%")).toBe(true)
	end)

	it("says it is ready with all of it", function()
		push({ goals = 0, speed = 2000, coins = 20000 })
		expect(Probe.shows(root, "Ready!")).toBe(true)
	end)

	it("goes away with a beast in the arms and after the last rebirth", function()
		push({ goals = 0 })
		ShopSteps.carry(harness, 1)
		expect(root.Visible).toBe(false)
		push({ trip = {} })
		expect(root.Visible).toBe(true)
		push({ rebirths = 10 })
		expect(root.Visible).toBe(false)
	end)
end)

describe("RebirthMeter on a phone", function()
	it("shows on the own plot, where the rebirth is, and not while the player trains", function()
		screen.destroy()
		local layer = Instance.new("Frame")
		layer.Size = UDim2.fromOffset(832, 395)
		layer.Parent = stage
		task.wait()
		screen = require(UI.Hud.RebirthMeter).build(layer, ctx)
		root = screen.instance :: Frame
		push({ goals = 0, plot = 1 })
		local seen = {}
		for _, place in { Steps.home, Vector3.new(0, 3, -30), Steps.home } do
			harness.ownPosition = place
			ClientHarness.advance(harness, 0.3)
			table.insert(seen, root.Visible)
		end
		push({ training = { speed = 0, at = 1000, rate = 5, boostedUntil = 0 } })
		table.insert(seen, root.Visible)

		expect(seen).toEqual({ true, false, true, false })
	end)
end)
