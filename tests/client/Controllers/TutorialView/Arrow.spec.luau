--!strict
-- Tests for the arrow of TutorialView from up close: it never fills the screen nor covers the hint, which
-- says what to do there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require(ReplicatedStorage.DevPackages.JestGlobals)
local TripConfig = require(ReplicatedStorage.Shared.Config.Trip)
local ClientContext = require(ReplicatedStorage.Shared.Types.ClientContext)
local ClientHarness = require(ReplicatedStorage.Tests.client.ClientHarness)
local ShopSteps = require(ReplicatedStorage.Tests.client.ShopSteps)

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest

-- Longer than the arrow takes to get anywhere, in frames of a sixtieth of a second.
local SETTLED = 120
local FRAME = 1 / 60

local harness: ClientHarness.Harness
local ctx: ClientContext.ClientContext

beforeEach(function()
	jest.resetModules()
	harness = ClientHarness.new()
	ctx = ClientHarness.boot(harness)
end)

afterEach(function()
	ClientHarness.destroy(harness)
end)

local function settle()
	for _ = 1, SETTLED do
		harness.frame:Fire(FRAME)
	end
end

-- Has the tutorial point `studs` from the camera, where the player is too unless a test moves them.
local function pointAt(studs: number)
	local at = { x = harness.here.X + studs, z = harness.here.Z }
	ShopSteps.pushRaw(harness, { tutorial = { step = 4, goal = "train", at = at } })
	settle()
end

local function arrow(): Model?
	local found = harness.viewRoot:FindFirstChild("TutorialArrow", true)
	return if found and found:IsA("Model") then found else nil
end

-- How tall the arrow looks from the camera: its height over how far it is.
local function look(): number
	local model = assert(arrow(), "expected the arrow")
	local away = (model:GetPivot().Position - harness.here).Magnitude
	return model:GetScale() / away
end

describe("The arrow of the tutorial from up close", function()
	it("looks as big from up close as from far away", function()
		pointAt(100)
		local far = look()
		for _, studs in { 60, 30, 15 } do
			pointAt(studs)
			expect(look() / far).toBeGreaterThan(0.85)
			expect(look() / far).toBeLessThan(1.15)
		end
	end)

	it("goes away once the player is there, and comes back when they leave", function()
		pointAt(30)
		expect(arrow()).never.toBeNil()
		-- Until the button that captures a beast shows, it still leads there.
		pointAt(TripConfig.CaptureDistance)
		expect(arrow()).never.toBeNil()
		pointAt(6)
		expect(arrow()).toBeNil()
		pointAt(30)
		expect(arrow()).never.toBeNil()
	end)

	it("goes away beside the camera, wherever the player is", function()
		harness.ownPosition = harness.here + Vector3.new(40, 0, 0)
		pointAt(1)
		expect(arrow()).toBeNil()
	end)

	it("goes away behind a window that is open", function()
		pointAt(30)
		ctx.PanelControls.open("Rebirth")
		settle()
		expect(arrow()).toBeNil()

		ctx.PanelControls.close()
		settle()
		expect(arrow()).never.toBeNil()
	end)
end)
