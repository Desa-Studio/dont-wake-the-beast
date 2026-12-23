--!strict
-- Tests for PlotLabels: the parts of the player's own plot say what they are for, and only there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local WorldLayout = require(ReplicatedStorage.Shared.Rules.WorldLayout)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local Steps = require(ReplicatedStorage.Tests.client.ScreenStates.Steps)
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

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	stage = Stage.mount()
	harness.guiRoot = stage
	ctx = ClientHarness.boot(harness)
	screen = require(UI.World.PlotLabels).build(stage, ctx)
end)

afterEach(function()
	screen.destroy()
	stage:Destroy()
	ClientHarness.destroy(harness)
end)

local function label(name: string): BillboardGui
	local found = stage:FindFirstChild(name, true)
	assert(found and found:IsA("BillboardGui"), "expected the label")
	return found
end

-- What is on the ground under the label `name`.
local function spot(name: string): { x: number, z: number }
	local anchor = label(name).Adornee
	assert(anchor and anchor:IsA("BasePart"), "expected what the label hangs from")
	expect(anchor.CanCollide or anchor.CanTouch or anchor.CanQuery).toBe(false)
	return { x = anchor.Position.X, z = anchor.Position.Z }
end

describe("PlotLabels", function()
	it("names the parts of the own plot, once the player has one", function()
		expect(label("DeliveryLabel").Enabled).toBe(false)

		Steps.push(harness, { plot = 2 })

		local plot = WorldLayout.plot(2)
		expect(label("DeliveryLabel").Enabled).toBe(true)
		expect(spot("DeliveryLabel")).toEqual(plot.delivery.center)
		expect(spot("PlateLabel")).toEqual(plot.plate.center)
		expect(spot("PenLabel")).toEqual(plot.pen)
		expect(Probe.shows(label("DeliveryLabel"), "Drop here!")).toBe(true)
		expect(Probe.shows(label("PlateLabel"), "Your coins")).toBe(true)
		expect(Probe.shows(label("PenLabel"), "Your pen")).toBe(true)
	end)

	it("says from the plaza which plot is the player's, and the rest only from near", function()
		Steps.push(harness, { plot = 1 })

		local halfRow = WorldLayout.rowWidth() / 2
		expect(label("PenLabel").MaxDistance).toBeGreaterThan(halfRow)
		expect(label("DeliveryLabel").MaxDistance).toBeLessThan(halfRow / 2)
	end)
end)

describe("PlotLabels while playing", function()
	it("hides one that a button would cover", function()
		Steps.push(harness, { plot = 1 })
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(80, 80)
		button.Parent = stage
		harness.toScreen = function(point: Vector3): Vector2?
			local isPlate = point.X == WorldLayout.plot(1).plate.center.x
			return if isPlate then button.AbsolutePosition else Vector2.new(600, 400)
		end
		ClientHarness.check(harness)

		expect(label("PlateLabel").Enabled).toBe(false)
		expect(label("DeliveryLabel").Enabled).toBe(true)
		button:Destroy()
		ClientHarness.check(harness)
		expect(label("PlateLabel").Enabled).toBe(true)
	end)

	it("pulses over the delivery zone only while a beast has to get there", function()
		local Motion = require(UI.Motion)
		Steps.push(harness, Steps.trip(0))
		expect(Motion.activeCount()).toBe(0)

		Steps.push(harness, Steps.trip(1))
		expect(Motion.activeCount()).toBe(1)
		screen.destroy()

		expect(Motion.activeCount()).toBe(0)
		expect(harness.viewRoot:FindFirstChild("DeliveryLabel", true)).toBeNil()
	end)
end)
